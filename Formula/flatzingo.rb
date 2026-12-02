class Flatzingo < Formula
  desc "FlatZinc frontend for Clingcon"
  homepage "https://github.com/potassco/flatzingo"
  url "https://github.com/potassco/flatzingo/archive/refs/tags/minizinc_challenge_2022.tar.gz"
  version "1.7.0"
  sha256 "e43f007075cc5975e82e1256c48a957b2d57b0e1183ab7d6b9c79bf0c512982b"
  license "MIT"
  revision 1

  # Upstream tags are named after the MiniZinc Challenge year and carry no version.
  livecheck do
    skip "No version information in upstream tags"
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "3e335397dcc18747e89a25be6f13810f51398da892f562a67349bbfe3e181ddd"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "b0d8049d13b399066da70ce130bcd3d73a56aa4c3acbaef60e8b1fc41532d9fd"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "25737d0dd7973d134a127e621b838288eb007f367b53500bb554c2cae241eff3"
  end

  depends_on "minizinc" => :test
  depends_on "clingcon"
  depends_on "fzn2lp"
  depends_on "python"

  # - `redefinitions.mzn` has a type error with MiniZinc 2.11, which makes
  #   every MiniZinc model fail.
  # - The reified table constraint holds when no row matches: it tests for at
  #   most one active row, not for at least one.
  patch :DATA

  def install
    libexec.install "fzn-flatzingo.sh", "fzn-flatzingo.py", "encodings"
    (bin / "fzn-flatzingo").write <<~EOS
      #!/bin/bash
      #{libexec}/fzn-flatzingo.sh "$@"
    EOS

    (share / "minizinc").mkpath
    (share / "minizinc").install "share/minizinc/flatzingo" => "flatzingo"

    inreplace "configuration/flatzingo.msc" do |s|
      s.gsub!(/"executable":\s+"[^"]*"/, "\"executable\": \"#{bin}/fzn-flatzingo\"")
      s.gsub!(/"mznlib":\s+"[^"]*"/, "\"mznlib\": \"#{share}/minizinc/flatzingo\"")
    end

    (share / "minizinc/solvers").mkpath
    (share / "minizinc/solvers").install "configuration/flatzingo.msc" => "flatzingo.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/fzn-flatzingo test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..2] of var 1..5: x;
      var bool: b;
      constraint b <-> table(x, [| 4, 5 | 2, 3 |]);
      constraint x[1] = 2 /\\ x[2] = 4;
      solve satisfy;
    EOS
    output = shell_output("minizinc --solver org.potassco.flatzingo test.mzn")
    assert_match "b = false;", output
    assert_match "----------", output
  end
end

__END__
diff --git a/share/minizinc/flatzingo/fzn_table_int_reif.mzn b/share/minizinc/flatzingo/fzn_table_int_reif.mzn
index 59fa81e..f7c8cc7 100644
--- a/share/minizinc/flatzingo/fzn_table_int_reif.mzn
+++ b/share/minizinc/flatzingo/fzn_table_int_reif.mzn
@@ -9,5 +9,5 @@ predicate fzn_table_int_reif(array[int] of var int: x, array[int, int] of int: t
     constraint forall(j in index_set_1of2(t)) (
       pb_eq_reif([t[j,i]=x[i] | i in index_set(x)], length(x), b[j])
     );
-  } in pb_le_reif(b, 1, r);
+  } in pb_ge_reif(b, 1, r);

diff --git a/share/minizinc/flatzingo/redefinitions.mzn b/share/minizinc/flatzingo/redefinitions.mzn
index 0f37f5c..bd60aa9 100644
--- a/share/minizinc/flatzingo/redefinitions.mzn
+++ b/share/minizinc/flatzingo/redefinitions.mzn
@@ -134,7 +134,7 @@ predicate array_bool_element(var int: x, array[int] of bool: a, var bool: z) =
     let {
       set of int: ix = index_set(a),
       set of int: yes = { i | i in index_set(a) where a[i]=true },
-      constraint x in { i | i in ix where a[i] in dom(z) }
+      constraint x in { i | i in ix where bool2int(a[i]) in dom(bool2int(z)) }
     } in
     z <-> x in yes;

