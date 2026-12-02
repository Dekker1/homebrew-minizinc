class FznPicat < Formula
  desc "FlatZinc solver based on the Picat Language SAT Engine"
  homepage "https://github.com/hakank/fzn_picat_sat"
  url "https://github.com/hakank/fzn_picat_sat/archive/72483c346295cad1374ac44276f7b297518c5a39.tar.gz"
  version "3.9"
  sha256 "e5380904f1fa1264f68bac1c987432f87ed5eb3d32d51e09025c03ca63233886"
  license "MPL-2.0"
  head "https://github.com/hakank/fzn_picat_sat.git", branch: "main"

  # Upstream has no tags, the version is the Picat version in the source.
  livecheck do
    skip "No version information available"
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "c20508dd164738d66d66241d92a0d86bd5c4744d16d9d93cc369ab18fab63f12"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "9c3e4ca431361a974f65384cf40e09858f7449bca52e90740be6695e0c525db1"
    sha256 cellar: :any,                 x86_64_linux: "00aa598fcdde629b2f480e4d7801bfb2c44767896b784f1620c8f4c176cf5a53"
  end

  depends_on "minizinc" => :test

  # The solver configuration and the MiniZinc library live in a separate repository.
  resource "fzn_picat" do
    url "https://github.com/nfzhou/fzn_picat/archive/a4baee3bbac1fb59b25506b8ee63cbc941868724.tar.gz"
    sha256 "7f426fa4df3d572a07b8cec6d390600812c02936805b46914108148263110adf"
  end

  def install
    makefile = OS.mac? ? "Makefile.fzn_picat_sat.mac" : "Makefile.fzn_picat_sat.linux64"
    cd "emu" do
      inreplace makefile do |s|
        s.gsub! "/usr/bin/gcc", ENV.cc, audit_result: false
        s.gsub! "/usr/bin/g++", ENV.cxx, audit_result: false
      end
      # Keep the optimisation levels of the upstream Makefile. With the default
      # `-Os`, clang needs more than ten minutes for the emulator loop in `toam.c`.
      if OS.mac?
        ENV.O1
        system "make", "-f", makefile, "toam.o"
      end
      ENV.O3
      system "make", "-f", makefile
      bin.install "fzn_picat_sat"
      bin.install_symlink "fzn_picat_sat" => "fzn-picat"
    end

    resource("fzn_picat").stage do
      (share/"minizinc/picat").install Dir["mznlib/*"]

      inreplace "picat.msc.in" do |s|
        s.gsub! "EXECUTABLE_LOCATION", bin/"fzn-picat"
        s.gsub! "MZNLIB_LOCATION", share/"minizinc/picat"
        s.gsub!(/"version":\s*"[^"]*"/, "\"version\": \"#{version}\"")
      end
      (share/"minizinc/solvers").install "picat.msc.in" => "picat.msc"
    end
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var 1..3: x :: output_var;
      var 1..3: y :: output_var;
      constraint int_lt(x, y);
      constraint int_eq(y, 2);
      solve satisfy;
    EOS
    output = shell_output("#{bin}/fzn-picat test.fzn")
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
    assert_match "q = [2, 4, 1, 3];", shell_output("minizinc --solver org.picat-lang.picat test.mzn")
  end
end
