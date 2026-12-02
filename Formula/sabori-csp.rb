class SaboriCsp < Formula
  desc "Constraint solver with nogood learning and FlatZinc support"
  homepage "https://github.com/tofjw/sabori_csp"
  url "https://github.com/tofjw/sabori_csp/archive/refs/tags/mznc20260617_1.tar.gz"
  version "20260617"
  sha256 "981a910e5b2c3f00b67d4e70e647f0c1dc2c6578068d44a61d81079b30e52310"
  license "MIT"
  head "https://github.com/tofjw/sabori_csp.git", branch: "main"

  # Upstream has no version tags, only tags for MiniZinc Challenge submissions.
  livecheck do
    url :stable
    regex(/^mznc(\d{8})(?:[._-]\d+)?$/i)
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build

  uses_from_macos "flex" => :build

  def install
    # `alarm` needs this header on macOS, upstream only builds on Linux
    inreplace "src/fzn/main.cpp", "#include <csignal>", "#include <csignal>\n#include <unistd.h>"

    system "cmake", "-S", ".", "-B", "build", "-DBUILD_TESTS=OFF", *std_cmake_args
    system "cmake", "--build", "build"
    bin.install "build/src/fzn/fzn_sabori"

    (share/"minizinc/sabori_csp").install Dir["share/minizinc/sabori_csp/*.mzn"]

    inreplace "share/minizinc/solvers/sabori_csp.msc.in" do |s|
      s.gsub! "@FZN_SABORI_EXECUTABLE@", bin/"fzn_sabori"
      s.gsub! "@SABORI_CSP_MZNLIB_DIR@", share/"minizinc/sabori_csp"
      s.gsub!(/"version":\s*"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share/"minizinc/solvers").install "share/minizinc/solvers/sabori_csp.msc.in" => "sabori_csp.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var 1..3: x :: output_var;
      var 1..3: y :: output_var;
      constraint int_lt(x, y);
      constraint int_eq(y, 2);
      solve satisfy;
    EOS
    output = shell_output("#{bin}/fzn_sabori test.fzn")
    assert_match "x = 1;", output
    assert_match "----------", output
  end
end
