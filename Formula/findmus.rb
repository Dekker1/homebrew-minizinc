class Findmus < Formula
  desc "Tool to find minimal unsatisfiable subsets of constraints in a MiniZinc instance"
  homepage "https://github.com/MiniZinc/FindMUS"
  url "https://github.com/MiniZinc/FindMUS/archive/refs/tags/2.11.0.tar.gz"
  sha256 "728dbc58fbd07885055c665826e176d16a09b1420b31c60efa2f0b3dff588544"
  license "MPL-2.0"
  head "https://github.com/MiniZinc/FindMUS.git", branch: "develop"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    rebuild 2
    sha256 arm64_tahoe:  "2bd53efc85543579e0505fcd73108203a1f5c2f95c4f75fcf779c162e11dce03"
    sha256 x86_64_linux: "27ae696b9940d848c52b99900cf46bccd8fdca4667f251b9ad279e13f32267e9"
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
