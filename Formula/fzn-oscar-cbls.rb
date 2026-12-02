class FznOscarCbls < Formula
  desc "Constraint-Based Local Search Backend for MiniZinc using Oscar CBLS"
  homepage "https://bitbucket.org/oscarlib/oscar/"
  url "https://bitbucket.org/oscarlib/oscar/get/58d01ac233c551fa3962fc096788b92eed6fbe1e.tar.gz"
  version "2021-08-22"
  sha256 "317ce5b739986bfaba1d29d95fa8a957b3ce1cc7f53fdefd57437f563d70c5c0"
  license "LGPL-3.0-or-later"
  head "https://bitbucket.org/oscarlib/oscar.git", branch: "oscar-fzn-dev"

  # The FlatZinc backend lives on the `oscar-fzn-dev` branch, which has no tags.
  livecheck do
    skip "No tagged releases of the FlatZinc backend"
  end

  bottle do
    root_url "https://ghcr.io/v2/dekker1/minizinc"
    manifest_sha256 "6ab32fa4dc61690fe8066e6fa2d1c6dc97d11d36c4797e92569f76671caf7a09"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "6d439b5e908c75bf5f33f1312164587643991905f8fd2344a58315f4da7faa4d"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "b5cb247fd676cc6226bf6e39cd7622e04651f1ae52a59b0d52f66fe9731ae63d"
  end

  # The build pins sbt 1.3.4. Its Scala 2.12.10 compiler fails on JDK 27 with
  # "bad constant pool index", before it reads any project source.
  depends_on "openjdk@17" => :build
  depends_on "sbt" => :build
  depends_on "minizinc" => :test
  depends_on "openjdk"

  # - Rename a private variable that hides `Iterable.empty`, which current
  #   Scala 2.13 compilers reject.
  # - Make the MiniZinc library valid for MiniZinc 2.11, which rejects
  #   multi-dimensional arrays as FlatZinc builtin arguments.
  patch :DATA

  def install
    ENV["JAVA_HOME"] = Language::Java.java_home("17")
    # The build asks for Scala 2.13.1, which cannot read JDK 17 class files.
    system "sbt", "-batch", 'set every scalaVersion := "2.13.18"', "oscarFznCbls/pack"

    libexec.install Dir["oscar-fzn-cbls/target/pack/lib/*.jar"]
    (bin/"fzn-oscar-cbls").write <<~SH
      #!/bin/bash
      export JAVA_HOME="#{Language::Java.overridable_java_home_env[:JAVA_HOME]}"
      exec "${JAVA_HOME}/bin/java" -cp "#{libexec}/*" oscar.flatzinc.cbls.FznOscarCbls "$@"
    SH

    (share/"minizinc/oscar_cbls").install Dir["minizinc/new_lib/*"]
    (share/"minizinc/solvers/fzn-oscar-cbls.msc").write <<~JSON
      {
        "name": "fzn-oscar-cbls",
        "version": "#{version}",
        "id": "org.oscar.fzn-oscar-cbls",
        "executable": "#{bin}/fzn-oscar-cbls",
        "mznlib": "#{share}/minizinc/oscar_cbls",
        "tags": ["ls", "cbls"],
        "stdFlags": ["-s", "-v", "-a", "-f"],
        "extraFlags": [
          ["--useCp", "Use CP to reduce domain bounds", "bool", "true"],
          ["-XallowCMG", "Experimental: allow compound move generation to be used", "bool", ""],
          ["-XCPProbe", "Experimental: use CMG for probing", "bool", ""]
        ]
      }
    JSON
  end

  test do
    (testpath/"test.fzn").write <<~EOS
      var bool: x1;
      solve satisfy;
    EOS
    assert_match "----------", shell_output("#{bin}/fzn-oscar-cbls test.fzn").strip

    (testpath/"test.mzn").write <<~EOS
      include "globals.mzn";
      array[1..3] of var 1..5: x;
      constraint table(x, [| 1, 2, 3 | 4, 5, 1 | 2, 2, 5 |]);
      constraint x[1] > 2;
      solve satisfy;
    EOS
    output = shell_output("minizinc --solver org.oscar.fzn-oscar-cbls test.mzn")
    assert_match "x = [4, 5, 1];", output

    # Propagation alone solves the model above. This one needs local search.
    (testpath/"queens.mzn").write <<~EOS
      include "globals.mzn";
      array[1..6] of var 1..6: q;
      constraint all_different(q);
      constraint all_different([q[i] + i | i in 1..6]);
      constraint all_different([q[i] - i | i in 1..6]);
      solve satisfy;
    EOS
    output = shell_output("minizinc --solver org.oscar.fzn-oscar-cbls queens.mzn")
    assert_match "----------", output
  end
end

__END__
diff --git a/minizinc/new_lib/fzn_table_bool.mzn b/minizinc/new_lib/fzn_table_bool.mzn
index a227bf2..9d3e713 100644
--- a/minizinc/new_lib/fzn_table_bool.mzn
+++ b/minizinc/new_lib/fzn_table_bool.mzn
@@ -3,4 +3,7 @@
 % consider each row in t to be a tuple and t as a set of tuples.
 %-----------------------------------------------------------------------------%

-predicate fzn_table_bool(array[int] of var bool: x, array[int, int] of bool: t);
\ No newline at end of file
+predicate fzn_table_bool(array[int] of var bool: x, array[int, int] of bool: t) =
+    fzn_table_bool(x, array1d(t));
+
+predicate fzn_table_bool(array[int] of var bool: x, array[int] of bool: t);
\ No newline at end of file
diff --git a/minizinc/new_lib/fzn_table_bool_reif.mzn b/minizinc/new_lib/fzn_table_bool_reif.mzn
index 5cf7331..db22a1d 100644
--- a/minizinc/new_lib/fzn_table_bool_reif.mzn
+++ b/minizinc/new_lib/fzn_table_bool_reif.mzn
@@ -4,4 +4,8 @@
 %-----------------------------------------------------------------------------%

 predicate fzn_table_bool_reif(array[int] of var bool: x, array[int, int] of bool: t,
+      var bool: b) =
+    fzn_table_bool_reif(x, array1d(t), b);
+
+predicate fzn_table_bool_reif(array[int] of var bool: x, array[int] of bool: t,
       var bool: b);
diff --git a/minizinc/new_lib/fzn_table_int.mzn b/minizinc/new_lib/fzn_table_int.mzn
index 1d40bac..a1b7d32 100644
--- a/minizinc/new_lib/fzn_table_int.mzn
+++ b/minizinc/new_lib/fzn_table_int.mzn
@@ -3,6 +3,9 @@
 % consider each row in t to be a tuple and t as a set of tuples.
 %-----------------------------------------------------------------------------%

-predicate fzn_table_int(array[int] of var int: x, array[int, int] of int: t);
+predicate fzn_table_int(array[int] of var int: x, array[int, int] of int: t) =
+    fzn_table_int(x, array1d(t));
+
+predicate fzn_table_int(array[int] of var int: x, array[int] of int: t);

 %-----------------------------------------------------------------------------%
diff --git a/minizinc/new_lib/fzn_table_int_reif.mzn b/minizinc/new_lib/fzn_table_int_reif.mzn
index ae310e3..4ba5913 100644
--- a/minizinc/new_lib/fzn_table_int_reif.mzn
+++ b/minizinc/new_lib/fzn_table_int_reif.mzn
@@ -1,5 +1,10 @@

-predicate fzn_table_int_reif(array[int] of var int: x, 
-			     array[int, int] of int: t,
+predicate fzn_table_int_reif(array[int] of var int: x,
+                             array[int, int] of int: t,
+                             var bool: b) =
+    fzn_table_int_reif(x, array1d(t), b);
+
+predicate fzn_table_int_reif(array[int] of var int: x,
+                             array[int] of int: t,
                              var bool: b);
 %-----------------------------------------------------------------------------%
diff --git a/minizinc/new_lib/redefinitions-2.5.2.mzn b/minizinc/new_lib/redefinitions-2.5.2.mzn
index ce0e589..b54e1f4 100644
--- a/minizinc/new_lib/redefinitions-2.5.2.mzn
+++ b/minizinc/new_lib/redefinitions-2.5.2.mzn
@@ -8,3 +8,18 @@ predicate array_var_int_element2d_nonshifted(var int: idx1, var int: idx2, array
 predicate array_var_bool_element2d_nonshifted(var int: idx1, var int: idx2, array[int,int] of var bool: x, var bool: c) =
   oscar_bool_element2d(idx1,idx2,array1d(x),index_set_1of2(x),index_set_2of2(x),c);

+
+% The solver has no float or set variables. These are the decompositions of
+% the MiniZinc standard library, which a solver must repeat when it overrides
+% this file.
+predicate array_var_float_element2d_nonshifted(var int: idx1, var int: idx2, array[int,int] of var float: x, var float: c) =
+  let {
+    int: dim = card(index_set_2of2(x));
+    int: min_flat = min(index_set_1of2(x)) * dim + min(index_set_2of2(x)) - 1;
+  } in array_var_float_element_nonshifted((idx1 * dim + idx2 - min_flat) :: domain, array1d(x), c);
+
+predicate array_var_set_element2d_nonshifted(var int: idx1, var int: idx2, array[int,int] of var set of int: x, var set of int: c) =
+  let {
+    int: dim = card(index_set_2of2(x));
+    int: min_flat = min(index_set_1of2(x)) * dim + min(index_set_2of2(x)) - 1;
+  } in array_var_set_element_nonshifted((idx1 * dim + idx2 - min_flat) :: domain, array1d(x), c);
diff --git a/oscar-cbls/src/main/scala/oscar/cbls/algo/heap/AggregatedBinomialHeap.scala b/oscar-cbls/src/main/scala/oscar/cbls/algo/heap/AggregatedBinomialHeap.scala
index 650ca86..d61b409 100644
--- a/oscar-cbls/src/main/scala/oscar/cbls/algo/heap/AggregatedBinomialHeap.scala
+++ b/oscar-cbls/src/main/scala/oscar/cbls/algo/heap/AggregatedBinomialHeap.scala
@@ -38,12 +38,12 @@ class AggregatedBinomialHeapQList[@specialized T](GetKey:T => Int,val maxPositio

   private[this] val a:Array[QList[T]] = Array.tabulate (maxPosition)(_ => null)

-  private[this] var empty:Boolean = true
+  private[this] var heapIsEmpty:Boolean = true

   /**makes the datastruct empty**/
   override def dropAll(): Unit ={
     for (i <- b) a(i) = null
-    empty = true
+    heapIsEmpty = true
     b.dropAll()
   }

@@ -53,7 +53,7 @@ class AggregatedBinomialHeapQList[@specialized T](GetKey:T => Int,val maxPositio
     if (otherWithSamePosition == null){
       a(position) = QList(elem)
       b.insert(position)
-      empty = false
+      heapIsEmpty = false
     }else{
       //this is the desired branch, as it is O(1)
       a(position) = QList(elem, otherWithSamePosition)
@@ -64,7 +64,7 @@ class AggregatedBinomialHeapQList[@specialized T](GetKey:T => Int,val maxPositio

   override def popFirsts:List[T] = throw new Error("too inefficient")

-  override def isEmpty:Boolean = empty
+  override def isEmpty:Boolean = heapIsEmpty
   override def size = throw new Error("too inefficient")

   override def getFirst: T = a(b.getFirst).head
@@ -76,7 +76,7 @@ class AggregatedBinomialHeapQList[@specialized T](GetKey:T => Int,val maxPositio
     a(position) = liste.tail
     if (liste.tail == null){
       b.popFirst()
-      empty = b.isEmpty
+      heapIsEmpty = b.isEmpty
     }
     toreturn
   }
