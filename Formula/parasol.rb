class Parasol < Formula
  desc "Multi-threaded portfolio executor for MiniZinc solvers"
  homepage "https://github.com/Portfolio-Solver-Platform/parasol"
  url "https://github.com/Portfolio-Solver-Platform/parasol/archive/refs/tags/v1.6.1.tar.gz"
  sha256 "f61070db92b8ae053ff80ba31179f92f9c5644570a8af8e5358ebcf38f607906"
  license "MIT"
  head "https://github.com/Portfolio-Solver-Platform/parasol.git", branch: "main"

  depends_on "rust" => :build
  depends_on "minizinc"

  def install
    system "cargo", "install", *std_cargo_args

    pkgshare.install "static-schedules"

    inreplace "minizinc/solvers/parasol.msc.template" do |s|
      s.gsub! "${EXE_PATH}", bin/"parasol"
      s.gsub!(/"version":\s*"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share/"minizinc/solvers").install "minizinc/solvers/parasol.msc.template" => "parasol.msc"
  end

  def caveats
    <<~EOS
      The default portfolio selector (`--ai simple`) and the `svc-*` selectors
      need `fzn2feat` from https://github.com/CP-Unibo/mzn2feat on your PATH.
      Homebrew does not provide it. Without it, use a static schedule:
        parasol sso model.mzn --ai none --static-runtime 1 \\
          --static-schedule #{opt_pkgshare}/static-schedules/example.csv
    EOS
  end

  test do
    (testpath/"test.mzn").write <<~EOS
      var 1..3: x;
      var 1..3: y;
      constraint x < y /\\ y = 2;
      solve satisfy;
    EOS
    (testpath/"schedule.csv").write "org.gecode.gecode,1\n"
    output = shell_output("#{bin}/parasol sso test.mzn -p 1 --ai none " \
                          "--static-schedule schedule.csv --static-runtime 1")
    assert_match "x = 1;", output
    assert_match "----------", output
  end
end
