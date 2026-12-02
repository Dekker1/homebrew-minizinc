class Chuffed < Formula
  desc "Lazy clause generation FlatZinc solver"
  homepage "https://github.com/chuffed/chuffed"
  url "https://github.com/chuffed/chuffed/archive/refs/tags/0.14.0.tar.gz"
  sha256 "8f0da88d498bc610d894b784da59f87e1e7570fe017dd7249cc90f6ae81f1267"
  license "MIT"
  head "https://github.com/chuffed/chuffed.git", branch: "master"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "0d6b6e00b85b7d6484caa23e2a3109387cd24deaee02c2d622a968b8751249c1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "e8fb429b5dbbb18e3c36c10f202aaa47bb66995bbd1a1a48ae4156010928e751"
    sha256 cellar: :any,                 x86_64_linux: "8934038ebde294005656836b86ff1f21170c9fd0a2787327e369b105dc0575cb"
  end

  depends_on "cmake" => :build
  depends_on "minizinc" => :test

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_equal "----------", shell_output("#{bin}/fzn-chuffed test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver org.chuffed.chuffed test.mzn")
  end
end
