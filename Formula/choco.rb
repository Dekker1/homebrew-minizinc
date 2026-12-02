class Choco < Formula
  include Language::Python::Shebang

  desc "Open-Source Java library for Constraint Programming and FlatZinc solver"
  homepage "https://choco-solver.org"
  url "https://github.com/chocoteam/choco-solver/archive/refs/tags/v6.0.3.tar.gz"
  sha256 "596ece7494e80087d7c5b53c4ae50774d610ba9aa5613a389a922cb575748bdd"
  license "BSD-4-Clause"
  head "https://github.com/chocoteam/choco-solver.git", branch: "master"

  # Upstream also has tags such as `mzn2020.6` and `choco-parsers-4.10.3.1`.
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "fbf217e1db716055723ca66d177aca3f66a9f504d988f05cfef183e711b85b27"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "83dfdc5603604a1403305464cb6964554ec5db22bcdc4d988226509f640407ac"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "bc659fb5a886f0529b6eb1c7142261dc5cef703403b34316769b946b5afb651c"
  end

  depends_on "maven" => :build
  depends_on "openjdk"
  depends_on "python@3.13"

  patch :DATA

  def install
    cd "parsers" do
      system "mvn", "clean", "package", "-DskipTests=true", "-Dmaven.javadoc.skip=true"
      libexec.install "target/choco-solver-#{version}-light.jar" => "choco-parsers-#{version}-light.jar"

      rewrite_shebang detected_python_shebang, "src/main/minizinc/fzn-choco.py"
      inreplace "src/main/minizinc/fzn-choco.py" do |s|
        s.gsub!(/JAR_FILE\s*=\s*'[^']*'/, "JAR_FILE='#{libexec}/choco-parsers-#{version}-light.jar'")
        s.gsub!("HOMEBREW_JAVA_HOME", Language::Java.java_home)
      end
      bin.install "src/main/minizinc/fzn-choco.py" => "fzn-choco"

      (share / "minizinc").mkpath
      (share / "minizinc").install "src/main/minizinc/mzn_lib" => "choco"

      inreplace "src/main/minizinc/choco.msc" do |s|
        s.gsub!(/"executable"\s*:\s*"[^"]*"/, "\"executable\": \"#{bin}/fzn-choco\"")
        s.gsub!(/"mznlib"\s*:\s*"[^"]*"/, "\"mznlib\": \"#{share}/minizinc/choco\"")
      end
      (share / "minizinc/solvers").mkpath
      (share / "minizinc/solvers").install "src/main/minizinc/choco.msc"
    end
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/fzn-choco test.fzn").strip
  end
end

__END__
diff --git a/parsers/src/main/minizinc/fzn-choco.py b/parsers/src/main/minizinc/fzn-choco.py
index c18dfdb..68e8915 100644
--- a/parsers/src/main/minizinc/fzn-choco.py
+++ b/parsers/src/main/minizinc/fzn-choco.py
@@ -1,3 +1,5 @@
+#!/usr/bin/env python3
+
 # Compilation mode, support OS-specific options
 # nuitka-project: --onefile
 # nuitka-project: --remove-output
@@ -112,7 +114,10 @@ if args.time_limit:
 if args.number_solutions:
     NB_SOLUTIONS = args.number_solutions

-arguments = f'-limit=[{TIME_LIMIT},{NB_SOLUTIONS}sols] -lvl {LOG_LEVEL}'
+limits = [f'{NB_SOLUTIONS}sols']
+if TIME_LIMIT >= 0:
+    limits.insert(0, str(TIME_LIMIT))
+arguments = f'-limit=[{",".join(limits)}] -lvl {LOG_LEVEL}'

 if args.all_solutions:
     arguments += ' -a'
@@ -129,7 +134,8 @@ if args.cp_profiler:
 if args.lazy_clause_generation:
     arguments += ' -lcg'

-cmd = f'java {args.jvm_args} -cp "{args.jar_file}" org.chocosolver.parser.flatzinc.ChocoFZN {args.fzn_file} {arguments}'
+os.environ.setdefault("JAVA_HOME", "HOMEBREW_JAVA_HOME")
+cmd = f'${{JAVA_HOME}}/bin/java {args.jvm_args} -cp "{args.jar_file}" org.chocosolver.parser.flatzinc.ChocoFZN {args.fzn_file} {arguments}'

 # if __lvl__ == 'INFO':
 #cprint(f'Running command: {cmd}')
