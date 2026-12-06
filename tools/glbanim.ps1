# Read rotation tracks from a .glb animation.
#   glbanim.ps1 <glb> list
#   glbanim.ps1 <glb> motion <anim> <regex>           max turn of each bone over the clip, and when
#   glbanim.ps1 <glb> sample <anim> <time> <regex>     local rotation (x y z w) at a time
#   glbanim.ps1 <glb> nodes <regex>                    node names (skeleton bones)
param([string]$Glb, [string]$Cmd, [string]$A1, [string]$A2, [string]$A3)
$ErrorActionPreference = 'Stop'
$b = [IO.File]::ReadAllBytes($Glb)
$total = [BitConverter]::ToUInt32($b, 8); $off = 12; $js = $null; $binOff = 0
while ($off -lt $total) {
  $ln = [BitConverter]::ToUInt32($b, $off); $typ = [BitConverter]::ToUInt32($b, $off + 4); $off += 8
  if ($typ -eq 0x4E4F534A) { $js = [Text.Encoding]::UTF8.GetString($b, $off, $ln) | ConvertFrom-Json }
  elseif ($typ -eq 0x004E4942) { $binOff = $off }
  $off += $ln
}
$NC = @{ SCALAR = 1; VEC3 = 3; VEC4 = 4 }
function Get-Acc([int]$i) {
  $a = $js.accessors[$i]; $bv = $js.bufferViews[$a.bufferView]
  if ($a.componentType -ne 5126) { throw "component type $($a.componentType) not handled" }
  $n = $NC[$a.type]; $base = $binOff + [int]$bv.byteOffset + [int]$a.byteOffset
  $stride = if ($bv.byteStride) { [int]$bv.byteStride } else { 4 * $n }
  $out = New-Object 'System.Collections.Generic.List[object]'
  for ($k = 0; $k -lt $a.count; $k++) {
    $p = $base + $k * $stride
    if ($n -eq 1) { $out.Add([BitConverter]::ToSingle($b, $p)) }
    else { $v = New-Object double[] $n; for ($c = 0; $c -lt $n; $c++) { $v[$c] = [BitConverter]::ToSingle($b, $p + 4 * $c) }; $out.Add($v) }
  }
  , $out
}
function Get-Tracks($anim) {
  $res = @{}
  foreach ($ch in $anim.channels) {
    if ($ch.target.path -ne 'rotation') { continue }
    $s = $anim.samplers[$ch.sampler]; $name = $js.nodes[$ch.target.node].name
    $res[$name] = @((Get-Acc $s.input), (Get-Acc $s.output))
  }
  $res
}
function Get-Ang($q0, $q1) { $d = [math]::Abs($q0[0]*$q1[0] + $q0[1]*$q1[1] + $q0[2]*$q1[2] + $q0[3]*$q1[3]); [math]::Round(2 * [math]::Acos([math]::Min(1.0, $d)) * 180 / [math]::PI, 1) }
function Get-At($times, $vals, [double]$t) {
  if ($t -le $times[0]) { return $vals[0] }
  for ($k = 1; $k -lt $times.Count; $k++) {
    if ($t -le $times[$k]) {
      $f = ($t - $times[$k-1]) / ($times[$k] - $times[$k-1]); $q0 = $vals[$k-1]; $q1 = $vals[$k]
      $d = $q0[0]*$q1[0] + $q0[1]*$q1[1] + $q0[2]*$q1[2] + $q0[3]*$q1[3]; $sg = if ($d -lt 0) { -1 } else { 1 }
      $r = 0..3 | ForEach-Object { $q0[$_] + $f * ($sg * $q1[$_] - $q0[$_]) }
      $l = [math]::Sqrt(($r | ForEach-Object { $_ * $_ } | Measure-Object -Sum).Sum); return ($r | ForEach-Object { $_ / $l })
    }
  }
  $vals[$vals.Count - 1]
}
function Get-TTracks($anim) {
  $res = @{}
  foreach ($ch in $anim.channels) {
    if ($ch.target.path -ne 'translation') { continue }
    $s = $anim.samplers[$ch.sampler]; $name = $js.nodes[$ch.target.node].name
    $res[$name] = @((Get-Acc $s.input), (Get-Acc $s.output))
  }
  $res
}
function Get-LerpAt($times, $vals, [double]$t) {
  if ($t -le $times[0]) { return $vals[0] }
  for ($k = 1; $k -lt $times.Count; $k++) {
    if ($t -le $times[$k]) { $f = ($t - $times[$k-1]) / ($times[$k] - $times[$k-1]); return (0..2 | ForEach-Object { $vals[$k-1][$_] + $f * ($vals[$k][$_] - $vals[$k-1][$_]) }) }
  }
  $vals[$vals.Count - 1]
}
$anims = @{}; foreach ($a in $js.animations) { $anims[$a.name] = $a }
switch ($Cmd) {
  'pose' {
    # Lua lines in RED axes (RED = gx, -gz, gy; quaternion vector part the same, w unchanged): bone rotations at time A2
    # for bones matching A3, plus WeaponLeft's local translation.
    $t = Get-Tracks $anims[$A1]; $tt = Get-TTracks $anims[$A1]; $x = [double]$A2
    foreach ($n in ($t.Keys | Where-Object { $_ -match $A3 } | Sort-Object)) {
      $q = Get-At $t[$n][0] $t[$n][1] $x
      "            {{ '{0}', {1:F6}, {2:F6}, {3:F6}, {4:F6} }}," -f $n, $q[0], (-$q[2]), $q[1], $q[3]
    }
    if ($tt['WeaponLeft']) { $v = Get-LerpAt $tt['WeaponLeft'][0] $tt['WeaponLeft'][1] $x; "        -- WeaponLeft T {0:F6}, {1:F6}, {2:F6}" -f $v[0], (-$v[2]), $v[1] }
  }
  'rest' { $js.nodes | Where-Object { $_.name -match $A1 } | ForEach-Object { "{0} T={1} R={2}" -f $_.name, (($_.translation | ForEach-Object { '{0:N4}' -f $_ }) -join ','), (($_.rotation | ForEach-Object { '{0:N4}' -f $_ }) -join ',') } }
  'sampleT' {
    $t = Get-TTracks $anims[$A1]
    foreach ($n in ($t.Keys | Where-Object { $_ -match $A3 } | Sort-Object)) {
      $v = Get-LerpAt $t[$n][0] $t[$n][1] ([double]$A2); "{0,-26} T {1,8:N4} {2,8:N4} {3,8:N4}" -f $n, $v[0], $v[1], $v[2]
    }
  }
  'series' {
    # angle from the clip's first key, every A3 seconds, for bones matching A2
    $t = Get-Tracks $anims[$A1]; $stepS = [double]$A3
    $names = $t.Keys | Where-Object { $_ -match $A2 } | Sort-Object
    $len = ($names | ForEach-Object { $t[$_][0][$t[$_][0].Count-1] } | Measure-Object -Maximum).Maximum
    "{0,-6} {1}" -f 't', ($names -join ' | ')
    for ($x = 0.0; $x -le $len + 1e-6; $x += $stepS) {
      $row = foreach ($n in $names) { $q0 = $t[$n][1][0]; $q = Get-At $t[$n][0] $t[$n][1] $x; '{0,5:N0}' -f (Get-Ang $q0 $q) }
      "{0,-6:N2} {1}" -f $x, ($row -join ' | ')
    }
  }
  'list' { foreach ($a in $js.animations) { $t = Get-Tracks $a; $len = ($t.Values | ForEach-Object { $_[0][$_[0].Count - 1] } | Measure-Object -Maximum).Maximum; "{0}: {1} rotation tracks, {2:N3}s" -f $a.name, $t.Count, $len } }
  'nodes' { $js.nodes | Where-Object { $_.name -match $A1 } | ForEach-Object { $_.name } }
  'motion' {
    $t = Get-Tracks $anims[$A1]
    foreach ($n in ($t.Keys | Where-Object { $_ -match $A2 } | Sort-Object)) {
      $times = $t[$n][0]; $vals = $t[$n][1]; $mx = 0; $when = 0
      for ($k = 0; $k -lt $vals.Count; $k++) { $g = Get-Ang $vals[0] $vals[$k]; if ($g -gt $mx) { $mx = $g; $when = $times[$k] } }
      "{0,-26} keys={1,3} max turn={2,6} deg at {3:N2}s" -f $n, $times.Count, $mx, $when
    }
  }
  'sample' {
    $t = Get-Tracks $anims[$A1]
    foreach ($n in ($t.Keys | Where-Object { $_ -match $A3 } | Sort-Object)) {
      $q = Get-At $t[$n][0] $t[$n][1] ([double]$A2); "{0,-26} {1,8:N4} {2,8:N4} {3,8:N4} {4,8:N4}" -f $n, $q[0], $q[1], $q[2], $q[3]
    }
  }
}
