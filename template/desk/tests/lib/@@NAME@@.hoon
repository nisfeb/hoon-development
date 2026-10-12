::  tests for lib/@@NAME@@.hoon's pure arms
::
/-  sur=@@NAME@@
/+  *test, lib=@@NAME@@
|%
++  test-bump-adds
  (expect-eq !>(5) !>((bump:lib 2 [%bump 3])))
++  test-bump-by-zero-keeps-count
  (expect-eq !>(7) !>((bump:lib 7 [%bump 0])))
--
