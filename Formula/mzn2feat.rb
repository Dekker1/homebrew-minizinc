class Mzn2feat < Formula
  include Language::Python::Shebang

  desc "Feature extractor for MiniZinc, FlatZinc and XCSP models"
  homepage "https://github.com/CP-Unibo/mzn2feat"
  url "https://github.com/CP-Unibo/mzn2feat/archive/12ed4c9e754a4f0aa13df4ac1df087ff0888e0b8.tar.gz"
  version "2026-06-12"
  sha256 "e801e72d118b32c7ebe7811c979d3229bdac30b50762ce0bdd0b399bb016371b"
  head "https://github.com/CP-Unibo/mzn2feat.git", branch: "master"

  # The newest tag is from 2018 and misses fixes that portfolio solvers need.
  livecheck do
    skip "No recent tagged releases"
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "0ee9ab13e31b4206af3dec766a26c4df76be6518273817c83ae3307fa45d5b0b"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "aa045397c04472bf1effcab1e05de4765509efaf289ef78e02cbe3e7c76e3dc3"
    sha256 cellar: :any,                 x86_64_linux: "de57da852d607ec0aef8ec379c0f5b2b8eb8554ef2561cbe72de0e39f8cff8b2"
  end

  depends_on "bison" => :build
  depends_on "minizinc"
  depends_on "python@3.13"

  uses_from_macos "flex" => :build
  uses_from_macos "libxml2"

  # - `fzn2feat` increments a past-the-end set iterator and crashes with libc++
  # - `xcsp2mzn` reads the front of an empty deque in a constructor, and has a
  #   friend declaration that current compilers reject
  # - `mzn2feat` writes temporary files into its own install directory, and
  #   finds its helper programs only through `PATH`
  patch :DATA

  def install
    system "make", "-C", "fzn2feat", "CC=#{ENV.cxx}"
    system "make", "-C", "xcsp2mzn"

    rewrite_shebang detected_python_shebang, "bin/mzn2feat"

    # `mzn2feat` locates its data files relative to its own real path.
    libexec.install "bin"
    (libexec/"fzn2feat").install "fzn2feat/features.id", "fzn2feat/features.descr"
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      solve satisfy;
    EOS
    count = shell_output("#{bin}/mzn2feat -p").strip.split(",").length
    assert_equal count, shell_output("#{bin}/mzn2feat -i test.mzn").strip.split(",").length

    system "minizinc", "-c", "--solver", "gecode", "--no-output-ozn", "test.mzn", "-o", "test.fzn"
    assert_equal count, shell_output("#{bin}/fzn2feat test.fzn csv").strip.split(",").length

    (testpath/"test.xml").write <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <instance>
      <presentation maxConstraintArity="2" format="XCSP 2.1"/>
      <domains nbDomains="1">
      <domain name="D0" nbValues="3">0..2</domain>
      </domains>
      <variables nbVariables="2">
      <variable name="V0" domain="D0"/>
      <variable name="V1" domain="D0"/>
      </variables>
      <predicates nbPredicates="1">
      <predicate name="P0">
      <parameters>int X0 int X1</parameters>
      <expression>
      <functional>ne(X0,X1)</functional>
      </expression>
      </predicate>
      </predicates>
      <constraints nbConstraints="1">
      <constraint name="C0" arity="2" scope="V0 V1" reference="P0">
      <parameters>V0 V1</parameters>
      </constraint>
      </constraints>
      </instance>
    XML
    assert_match "constraint", shell_output("#{bin}/xcsp2mzn test.xml")
  end
end

__END__
diff --git a/bin/mzn2feat b/bin/mzn2feat
index cf6d2e3..713317e 100755
--- a/bin/mzn2feat
+++ b/bin/mzn2feat
@@ -33,6 +33,7 @@ import sys
 import getopt
 import json
 import signal
+import tempfile
 import os
 from os import remove
 from os.path import splitext, basename
@@ -44,7 +45,7 @@ MZN2FEAT_HOME = os.path.realpath(__file__).split('/')[:-2]
 MZN2FEAT_HOME = '/'.join(MZN2FEAT_HOME)
 IDENT_FILE = MZN2FEAT_HOME + '/fzn2feat/features.id'
 DESCR_FILE = MZN2FEAT_HOME + '/fzn2feat/features.descr'
-TMP_DIR = MZN2FEAT_HOME + '/tmp'
+TMP_DIR = tempfile.gettempdir()
 MZNLIB = MZN2FEAT_HOME + '/mznlib'
 TMP_MZN = None
 TMP_FZN = None
@@ -82,7 +83,7 @@ def xcsp2mzn(xcsp_file):
     """
     global PID, KEEP, MZNLIB, TMP_MZN
     TMP_MZN = TMP_DIR + '/' + gethostname() + '_' + str(os.getpid()) + '.mzn'
-    cmd = 'xcsp2mzn ' + xcsp_file
+    cmd = MZN2FEAT_HOME + '/bin/xcsp2mzn ' + xcsp_file
     proc = Popen(cmd.split(), stdout=open(TMP_MZN, 'w'))
     PID = proc.pid
     proc.communicate()
@@ -119,7 +120,7 @@ def fzn2feat(fzn_file, output, redirect):
     Extracts features from a FlatZinc model.
     """
     global PID, KEEP, TMP_FZN, TMP_MZN
-    cmd = 'fzn2feat ' + fzn_file + ' ' + output
+    cmd = MZN2FEAT_HOME + '/bin/fzn2feat ' + fzn_file + ' ' + output
     if redirect:
         out = open(redirect, 'w')
     else:
diff --git a/fzn2feat/expr.cc b/fzn2feat/expr.cc
index d73091e..f3ac15b 100644
--- a/fzn2feat/expr.cc
+++ b/fzn2feat/expr.cc
@@ -260,7 +260,6 @@ public:
     expr_set::iterator it = val->begin();
     for (int i = a; i <= b; ++i) {
       val->insert(it, new int_expr(i));
-      ++it;
     }
   }

diff --git a/xcsp2mzn/xcsp-parser/XMLParser.hh b/xcsp2mzn/xcsp-parser/XMLParser.hh
index 5cf9454..ad62db4 100644
--- a/xcsp2mzn/xcsp-parser/XMLParser.hh
+++ b/xcsp2mzn/xcsp-parser/XMLParser.hh
@@ -453,8 +453,6 @@ namespace CSPXMLParser
     public:
       DomainTagAction(XMLParser *parser): TagAction(parser), dotdot("..") 
       {
-	this->parser->stateStack.front().setAllAbridgedAllowed(false);
-	this->parser->stateStack.front().subtagAllowed=false;
       }

       virtual const char *getTagName() {return "domain";}
@@ -824,6 +822,8 @@ namespace CSPXMLParser
       }
     };

+    class ParametersTagAction;
+
     class PredicateTagAction : public TagAction
     {
     public:
@@ -865,7 +865,7 @@ namespace CSPXMLParser
 				   // formal parameters

       // this class may alter parametersInfo
-      friend class XMLParser<Callback,ASTFactory,XMLString,XMLLibraryAttributeList>::ParametersTagAction;  
+      friend class ParametersTagAction;
     };


