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

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "33df52b791d84d6785fb4d6b0a3287bf9a44f56aa52848eb5e531ce96b48c08e"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "7b36c5f19b64fdb4a42a163091e108c0822a35e94e9af3839022c8bdc721d977"
    sha256 cellar: :any,                 x86_64_linux: "4992c5e1dbece861163dbfa9e7955ef1515492f327fffb6e6a637b065b137714"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "minizinc" => :test

  uses_from_macos "flex" => :build

  # `alarm` needs `unistd.h` on macOS, upstream only builds on Linux
  patch :DATA

  def install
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

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver io.github.tofjw.sabori_csp test.mzn")
  end
end

__END__
diff --git a/src/fzn/main.cpp b/src/fzn/main.cpp
index fe4e257..cac8cdd 100644
--- a/src/fzn/main.cpp
+++ b/src/fzn/main.cpp
@@ -9,6 +9,7 @@
 #include <optional>
 #include <limits>
 #include <csignal>
+#include <unistd.h>
 #include <atomic>
 #include <algorithm>
 #include <iomanip>
