class Findmus < Formula
  desc "Tool to find minimal unsatisfiable subsets of constraints in a MiniZinc instance"
  homepage "https://github.com/MiniZinc/FindMUS"
  url "https://github.com/MiniZinc/FindMUS/archive/refs/tags/2.11.1.tar.gz"
  sha256 "8795b6c785202dc7436d93a60f4078cac99adb17d3c028fa99cdc34bb18a35a0"
  license "MPL-2.0"
  head "https://github.com/MiniZinc/FindMUS.git", branch: "develop"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "b3e5fbede6c491f3a99a51646443f180d6f8e5a00516dfefb23ee1acb98919f3"
    sha256 arm64_tahoe:  "0767d3730820695c9cbafa516555e661a0d289353afa65af5ddeebd2fe7cc7f1"
    sha256 x86_64_linux: "7d873d1a80b51550cc581d29ed35674296d5338b3e30afe9206282c43af9f5d7"
  end

  depends_on "cmake" => :build
  # cbc, cgl, clp, coinutils, gecode, osi and qtbase are minizinc dependencies
  # that the findmus binary links against transitively.
  depends_on "cbc"
  depends_on "cgl"
  depends_on "clp"
  depends_on "coinutils"
  depends_on "gecode"
  depends_on "minizinc"
  depends_on "osi"
  depends_on "qtbase"

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    # findMUS looks for the MiniZinc standard library next to its own binary
    # and ignores `--stdlib-dir` for its internal solver, so point it at the
    # library of the `minizinc` formula.
    libexec.install bin/"findMUS"
    (bin/"findMUS").write_env_script libexec/"findMUS",
                                     MZN_STDLIB_DIR: Formula["minizinc"].opt_share/"minizinc"
  end

  test do
    (testpath/"test.mzn").write <<~EOS
      var 1..10: x;
      var 1..10: y;

      constraint x < y;
      constraint y < x;
    EOS

    assert_match(/MUS: 0 1/, shell_output("minizinc --solver findmus test.mzn").strip)
  end
end
