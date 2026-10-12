::  tests for app/@@NAME@@.hoon, driven in-process with test-agent
::
/-  sur=@@NAME@@
/+  *test-agent
/=  agent  /app/@@NAME@@
|%
++  test-poke-bumps-counter
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  caz=(list card)  bind:m  (do-init %@@NAME@@ agent)
  ;<  ~  bind:m  (ex-cards caz ~)
  ;<  ~  bind:m  (ex-scry-result /x/count !>(0))
  ;<  caz=(list card)  bind:m  (do-poke %@@NAME@@-action !>(`action:sur`[%bump 2]))
  ;<  ~  bind:m  (ex-cards caz ~)
  ;<  caz=(list card)  bind:m  (do-poke %@@NAME@@-action !>(`action:sur`[%bump 3]))
  ;<  ~  bind:m  (ex-cards caz ~)
  (ex-scry-result /x/count !>(5))
::
++  test-state-survives-reload
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  *  bind:m  (do-init %@@NAME@@ agent)
  ;<  *  bind:m  (do-poke %@@NAME@@-action !>(`action:sur`[%bump 4]))
  ;<  *  bind:m  (do-load agent ~)
  (ex-scry-result /x/count !>(4))
::
++  test-foreign-poke-refused
  %-  eval-mare
  =/  m  (mare ,~)
  ^-  form:m
  ;<  *  bind:m  (do-init %@@NAME@@ agent)
  ;<  ~  bind:m  (set-src ~nec)
  ;<  ~  bind:m  (ex-fail (do-poke %@@NAME@@-action !>(`action:sur`[%bump 1])))
  ;<  ~  bind:m  (set-src ~zod)
  (ex-scry-result /x/count !>(0))
--
