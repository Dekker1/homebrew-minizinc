class Jacop < Formula
  desc "FlatZinc interface for the JaCoP constraint programming solver"
  homepage "https://github.com/radsz/jacop"
  # The MiniZinc library of tag 4.10.0 fails with MiniZinc 2.8.1 and later.
  # Upstream fixed it nine days after the tag and has no newer release.
  url "https://github.com/radsz/jacop/archive/f5444652f1d8a9eed4164171a9a9cd59e4a49cfa.tar.gz"
  version "4.10.0-20231203"
  sha256 "42f76b4b52714315f3ab3ddbbb2d75165b4aff7db82e1e893b1767d732ab2e75"
  license "AGPL-3.0-or-later"
  head "https://github.com/radsz/jacop.git", branch: "develop"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "0119de80f267b4f2cddff6b6f3ca6931efd051df3b18548276a48f4608d9ac19"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "8a1da04a5c513e8ba7f66a548fb5160794790c8607ef29c930a1ba706df811b6"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "5a42fe4fb10c8baa4c965adb7eaa5d27fb01ca9c02ac0c488ff547ace99c4bfd"
  end

  depends_on "maven" => :build
  depends_on "minizinc" => :test
  depends_on "openjdk"

  def install
    system "mvn", "clean", "package", "-DskipTests=true", "-Dmaven.javadoc.skip=true"
    jar = Dir["target/jacop-*.jar"].grep_v(/-(sources|javadoc)\.jar$/).fetch(0)
    libexec.install jar => "jacop.jar"
    bin.write_jar_script libexec/"jacop.jar", "fzn-jacop"

    (share / "minizinc").mkpath
    (share / "minizinc").install "src/main/minizinc/org/jacop/minizinc" => "jacop"

    inreplace "src/main/minizinc/org.jacop.msc" do |s|
      s.gsub!(/"executable":\s+"[^"]*"/, "\"executable\": \"#{bin}/fzn-jacop\"")
      s.gsub!(/"mznlib":\s+"[^"]*"/, "\"mznlib\": \"#{share}/minizinc/jacop\"")
    end
    (share / "minizinc/solvers").mkpath
    (share / "minizinc/solvers").install "src/main/minizinc/org.jacop.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/fzn-jacop test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver org.jacop test.mzn")
  end
end
