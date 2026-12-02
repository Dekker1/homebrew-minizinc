class Parasol < Formula
  desc "Multi-threaded portfolio executor for MiniZinc solvers"
  homepage "https://github.com/Portfolio-Solver-Platform/parasol"
  url "https://github.com/Portfolio-Solver-Platform/parasol/archive/refs/tags/v1.6.1.tar.gz"
  sha256 "f61070db92b8ae053ff80ba31179f92f9c5644570a8af8e5358ebcf38f607906"
  license "MIT"
  head "https://github.com/Portfolio-Solver-Platform/parasol.git", branch: "main"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "a90e9a7b026f637debd080bc2cdd7b6941f3c59cde69e8597072a329ab6d7d34"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "a55482b6dfa424e74da0d965fb38cf7305a8c53d6e6dd368ea923868ef0faa7d"
    sha256 cellar: :any,                 x86_64_linux: "f970790b89be8a821724f1acef8e7921a7cb90d861f9b273411c9097ad57845e"
  end

  depends_on "rust" => :build
  depends_on "minizinc"
  depends_on "mzn2feat"

  def install
    system "cargo", "install", *std_cargo_args

    pkgshare.install "static-schedules"

    inreplace "minizinc/solvers/parasol.msc.template" do |s|
      s.gsub! "${EXE_PATH}", bin/"parasol"
      s.gsub!(/"version":\s*"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share/"minizinc/solvers").install "minizinc/solvers/parasol.msc.template" => "parasol.msc"
  end

  test do
    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS

    # The default selector extracts features with `fzn2feat` before it starts solvers.
    output = shell_output("#{bin}/parasol sso test.mzn -p 1")
    assert_match "q = [2, 4, 1, 3];", output
    assert_match "----------", output

    (testpath/"schedule.csv").write "org.gecode.gecode,1\n"
    output = shell_output("#{bin}/parasol sso test.mzn -p 1 --ai none " \
                          "--static-schedule schedule.csv --static-runtime 1")
    assert_match "q = [2, 4, 1, 3];", output
    assert_match "----------", output
  end
end
