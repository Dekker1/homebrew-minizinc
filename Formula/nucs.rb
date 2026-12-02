class Nucs < Formula
  include Language::Python::Virtualenv

  desc "Constraint solver written in Python with NumPy and Numba"
  homepage "https://github.com/yangeorget/nucs"
  url "https://github.com/yangeorget/nucs/archive/refs/tags/v19.0.0.tar.gz"
  sha256 "d909f9951be8199cf0dd0f15349dd5d611c02d66927798953dc57f84329b09bf"
  license "MIT"
  head "https://github.com/yangeorget/nucs.git", branch: "main"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "53a5dcb737a84571fd039bac268d4bd4395f7eead08af49b6ae7503a11c56748"
    sha256 cellar: :any, arm64_tahoe:  "b3631bce649fad435f7ad0d7136c45ceb2c898b5f0eff20dd0c09e0994495249"
    sha256 cellar: :any, x86_64_linux: "dca2829dd566a0681674695d90ebe7dab4d6a541a03459aa48b65bf4cba222c7"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "minizinc" => :test
  depends_on "llvm@22"
  depends_on "python@3.15"

  on_linux do
    depends_on "patchelf" => :build
    depends_on "openblas"
  end

  resource "llvmlite" do
    url "https://files.pythonhosted.org/packages/11/c5/907cec40688a34eb489cded74d555e1ee4af8cf49d83e03dba2c2d4cfe27/llvmlite-0.50.0.tar.gz"
    sha256 "f2a2cd6ec9ffcc1b7147dea0d7a49efebf17a2b434e0c2844fe175999d571eb4"
  end

  resource "markdown-it-py" do
    url "https://files.pythonhosted.org/packages/16/fc/cee2c45553c9a9bf77d8b0c391560c556d7ed756b1f0bb35eb5d48db09ea/markdown_it_py-4.3.0.tar.gz"
    sha256 "91a58fa5b72c71a40cf7177250fd767480d7a2bb3ac426ccfb76fb90305fdaaa"
  end

  resource "mdurl" do
    url "https://files.pythonhosted.org/packages/d6/54/cfe61301667036ec958cb99bd3efefba235e65cdeb9c84d24a8293ba1d90/mdurl-0.1.2.tar.gz"
    sha256 "bb413d29f5eea38f31dd4754dd7377d4465116fb207585f97bf925588687c1ba"
  end

  resource "numba" do
    url "https://files.pythonhosted.org/packages/4e/cd/e8280f9ffa30fea9fabc5341223701231fcc5d53a31f51419d42d4bec3a6/numba-0.68.0.tar.gz"
    sha256 "8a781de54b980b98f43bff7f1093701b5f07c80d031c7cfa8a87493d8bf73f2d"
  end

  resource "numpy" do
    url "https://files.pythonhosted.org/packages/13/01/11703282db468b85f6f7b8c7f22d058de5970d5c7e60a3a8aaa313c3de36/numpy-2.5.3.tar.gz"
    sha256 "df2d5874ff183595a4ba404edd04f6bd9b5505c1d7708573f6a6c17489a67563"
  end

  resource "pygments" do
    url "https://files.pythonhosted.org/packages/49/2e/ced460408999b33da6b31b0021b0f37d329e202d4169aeb164493778f25b/pygments-2.21.0.tar.gz"
    sha256 "610ca751c9bc2492b38eb9a38a7fbc93edbbb2d7182edaf34e66ae493dee5c8c"
  end

  resource "rich" do
    url "https://files.pythonhosted.org/packages/c0/8f/0722ca900cc807c13a6a0c696dacf35430f72e0ec571c4275d2371fca3e9/rich-15.0.0.tar.gz"
    sha256 "edd07a4824c6b40189fb7ac9bc4c52536e9780fbbfbddf6f1e2502c31b068c36"
  end

  # Build backend for `numba`, which is installed without build isolation.
  resource "setuptools" do
    url "https://files.pythonhosted.org/packages/70/b3/c19426f783614d625699a4b247faf628ea9ab1db228674491767b417f9e1/setuptools-84.2.1.tar.gz"
    sha256 "3ff8b3b5492a0aa66960f4419365a86b84e013070d4313e4d4a6894f5d64d6bc"
  end

  def install
    # Link llvmlite to the shared LLVM library of the `llvm@22` formula.
    ENV["LLVMLITE_SHARED"] = "1"
    venv = virtualenv_install_with_resources without: "numba"

    # Install `numba` without build isolation, so that it builds against the
    # `numpy` in the virtualenv and not against a second copy.
    venv.pip_install(resource("numba"), build_isolation: false)

    fzn_share = venv.site_packages/"nucs/fzn/share"
    cp fzn_share/"nucs.msc", "nucs.msc"
    inreplace "nucs.msc" do |s|
      s.gsub!(/"executable":\s*"[^"]*"/, "\"executable\": \"#{bin}/fzn-nucs\"")
      s.gsub!(/"mznlib":\s*"[^"]*"/, "\"mznlib\": \"#{fzn_share}/minizinc/nucs\"")
      s.gsub!(/"version":\s*"[^"]*"/, "\"version\": \"#{version}\"")
    end
    (share/"minizinc/solvers").install "nucs.msc"
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var 1..3: x :: output_var;
      var 1..3: y :: output_var;
      constraint int_lt(x, y);
      constraint int_eq(y, 2);
      solve satisfy;
    EOS
    output = shell_output("#{bin}/fzn-nucs test.fzn")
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
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver org.nucs.nucs test.mzn")
  end
end
