class Pumpkin < Formula
  desc "Lazy clause generation constraint solver written in Rust"
  homepage "https://github.com/ConSol-Lab/Pumpkin"
  url "https://github.com/ConSol-Lab/Pumpkin/archive/refs/tags/pumpkin-solver-v0.5.0.tar.gz"
  sha256 "ed3e8005234027b0b5094fe4e09ea28f4ebea5ec1bc7c21be632f3b5894fbe63"
  license "Apache-2.0"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "1d8fc34dad614f8afbec82d1c582ee56327aa59dfaec8026daa18f32ea69dfff"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "836218547559a048f75531173c47ca363461ecc50c18d6079b06b680310f8f0a"
    sha256 cellar: :any,                 x86_64_linux: "4fce6f07ba96c800383b87090f80811e40fe984ac9b02fa1bc5c5e3d31319d72"
  end

  depends_on "rust" => :build
  depends_on "minizinc" => :test

  def install
    chdir "pumpkin-solver" do
      system "cargo", "install", *std_cargo_args
    end

    (share / "minizinc").mkpath
    (share / "minizinc").install "minizinc/lib" => "pumpkin"

    inreplace "minizinc/pumpkin.msc" do |s|
      s.gsub!(/"executable":\s+"[^"]*"/, "\"executable\": \"#{bin}/pumpkin-solver\"")
      s.gsub!(/"mznlib":\s+"[^"]*"/, "\"mznlib\": \"#{share}/minizinc/pumpkin\"")
      s.gsub!(/"version":\s+"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share / "minizinc/solvers").mkpath
    (share / "minizinc/solvers").install "minizinc/pumpkin.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_equal "----------", shell_output("#{bin}/pumpkin-solver test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..4] of var 1..4: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..4]);
      constraint all_different([q[i] - i | i in 1..4]);
      constraint q[1] = 2;
      solve satisfy;
    EOS
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver nl.tudelft.algorithmics.pumpkin test.mzn")
  end
end
