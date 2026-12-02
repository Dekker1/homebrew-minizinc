class Parasol < Formula
  desc "Multi-threaded portfolio executor for MiniZinc solvers"
  homepage "https://github.com/Portfolio-Solver-Platform/parasol"
  url "https://github.com/Portfolio-Solver-Platform/parasol/archive/refs/tags/v1.6.1.tar.gz"
  sha256 "f61070db92b8ae053ff80ba31179f92f9c5644570a8af8e5358ebcf38f607906"
  license "MIT"
  head "https://github.com/Portfolio-Solver-Platform/parasol.git", branch: "main"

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
