class Nucs < Formula
  include Language::Python::Virtualenv

  desc "Constraint solver written in Python with NumPy and Numba"
  homepage "https://github.com/yangeorget/nucs"
  url "https://github.com/yangeorget/nucs/archive/refs/tags/v20.1.3.tar.gz"
  sha256 "daba7bbe06b66f943fa4fe6d991348dbade137586b5cec816ee22bd5d6eda2de"
  license "MIT"
  head "https://github.com/yangeorget/nucs.git", branch: "main"

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "f201c670e9bc6afb26f6fea203b003dde2db98a6f5fadc50d2e475cea7565430"
    sha256 cellar: :any, arm64_tahoe:  "1d0ad6985230967d0df3f30ee7b5455d469506af9aee2f773d05527715bbf19f"
    sha256 cellar: :any, x86_64_linux: "ba27bf902e07cd0970a7510dcec167d96d4e75b08eeb7cbedc389a50ac42dc9d"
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
    url "https://files.pythonhosted.org/packages/d6/42/7307c420a8571c10f5a10ecc9f5cccbb433093f4ba69e03f32efb09e05e6/markdown_it_py-4.4.0.tar.gz"
    sha256 "fd3818d620986c906b06e15cd8d2013a55fe58c948ce1fe6f2ebf926145a0503"
  end

  resource "mdurl" do
    url "https://files.pythonhosted.org/packages/d6/54/cfe61301667036ec958cb99bd3efefba235e65cdeb9c84d24a8293ba1d90/mdurl-0.1.2.tar.gz"
    sha256 "bb413d29f5eea38f31dd4754dd7377d4465116fb207585f97bf925588687c1ba"
  end

  resource "numba" do
    url "https://files.pythonhosted.org/packages/0f/a4/a60b14d955b898ce00d815dfe14435ae3b30c1dd2587aa0a172e92310cf8/numba-0.68.1.tar.gz"
    sha256 "9de461812470173a14eeb7e0bbd27c897dffe835402a33861166842fc5f6ea57"
  end

  resource "numpy" do
    url "https://files.pythonhosted.org/packages/95/b0/c7453d0b6e2073c3264468b106ee1563750cecc910965e67357e3698c83e/numpy-2.5.4.tar.gz"
    sha256 "9a94cf751c9ad8ebaa835bcd3d40dacf8534ad086b88c38029b65123c7999d2a"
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
