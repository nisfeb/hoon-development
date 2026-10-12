::  @@NAME@@: pure helpers for the agent
::
/-  sur=@@NAME@@
|%
::  +bump: the counter after one action
++  bump
  |=  [count=@ud act=action:sur]
  ^-  @ud
  ?-  -.act
    %bump  (add count by.act)
  ==
--
