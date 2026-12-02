class Clingcon < Formula
  desc "Answer set solver for constraint logic programs built upon clingo"
  homepage "https://potassco.org/"
  url "https://github.com/potassco/clingcon/archive/refs/tags/v5.2.2.tar.gz"
  sha256 "0a8de42d7a0b7456b48bd40c2abcf5ba4cac7fe555430bf390e3c9609e9d729f"
  license "MIT"
  revision 1

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "8edbb3aa8c454d5256377eca2e5551f238c26a911faa2b15192d4ef7eee060e5"
    sha256 cellar: :any, arm64_tahoe:  "86b270a007d3f5f4ef7b71830ee0b1e853150a4cf44dcc6064ccf69c64da4fcb"
    sha256 cellar: :any, x86_64_linux: "d83bf25350f17155dd938b9e8088f9a37c6e6fd6d4d674d20523c98f1ca417c1"
  end

  depends_on "cmake" => :build
  depends_on "clingo"
  depends_on "python@3.15" # the same Python as the `clingo` module

  def install
    site_packages = prefix/Language::Python.site_packages(python3)
    system "cmake", "-S", ".", "-B", "build",
           "-DPYCLINGCON_ENABLE=require",
           "-DPython_EXECUTABLE=#{python3}",
           "-DPYCLINGCON_INSTALL_DIR=#{site_packages}",
           *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_match(/clingcon version/, shell_output("#{bin}/clingcon --help").strip)

    (testpath/"queens.lp").write <<~EOS
      #const n = 4.
      p(1..n).
      &dom { 1..n } = q(N) :- p(N).
      &distinct { q(N)+0 : p(N) }.
      &distinct { q(N)-N : p(N) }.
      &distinct { q(N)+N : p(N) }.
    EOS

    # clingcon exits with 10 when the program is satisfiable
    assert_match(/SATISFIABLE/, shell_output("#{bin}/clingcon queens.lp", 10).strip)

    system python3, "-c", "import clingcon"
  end
end
