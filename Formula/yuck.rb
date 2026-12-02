class Yuck < Formula
  desc "Local-search constraint solver with FlatZinc interface"
  homepage "https://github.com/informarte/yuck"
  url "https://github.com/informarte/yuck.git",
     tag:      "20260620",
     revision: "aeef087cd8f64699663cb742fb560ebc47227202"
  license "MPL-2.0"
  revision 1
  head "https://github.com/informarte/yuck.git", branch: "master"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "053b2105ab071b60e4f092d083511559bc48146aa4a9a09a5f90baf70d07616f"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "30ebbce20ef1c9f39e93d50ed66638ad3bc782a7ff3f8663b2137121fd94f9a2"
  end

  depends_on "minizinc" => :test
  depends_on "coreutils" # realpath in script
  depends_on "openjdk"

  def install
    ENV["JAVA_HOME"] = Language::Java.java_home
    ENV["COURSIER_CACHE"] = "#{HOMEBREW_CACHE}/coursier/v1"
    ENV["COURSIER_ARCHIVE_CACHE"] = "#{HOMEBREW_CACHE}/coursier/arc"
    ENV["COURSIER_JVM_CACHE"] = "#{HOMEBREW_CACHE}/coursier/jvm"

    system "./mill", "--no-daemon", "yuck.corePackage"

    out_loc = buildpath / Dir.glob("out/yuck/corePackage.dest/yuck-*")[0]

    inreplace (out_loc / "bin/yuck") do |s|
      s.gsub!("APP_HOME/lib", "APP_HOME/libexec")
      s.gsub!("\njava ", "\n\"${JAVA_HOME:-#{Language::Java.java_home}}/bin/java\" ")
    end
    bin.install (out_loc / "bin/yuck")

    prefix.install (out_loc / "lib") => "libexec"

    (share / "minizinc").mkpath
    (share / "minizinc").install (out_loc / "mzn/lib") => "yuck"

    inreplace "resources/mzn/yuck.msc.in" do |s|
      s.gsub!(/"executable":\s+"[^"]*"/, "\"executable\": \"#{bin}/yuck\"")
      s.gsub!(/"mznlib":\s+"[^"]*"/, "\"mznlib\": \"#{share}/minizinc/yuck\"")
      s.gsub!(/"version":\s+"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share / "minizinc/solvers").mkpath
    (share / "minizinc/solvers").install "resources/mzn/yuck.msc.in" => "yuck.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/yuck test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver yuck test.mzn")
  end
end
