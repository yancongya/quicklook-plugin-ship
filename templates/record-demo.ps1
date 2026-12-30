<#
.SYNOPSIS
  Template: records a scripted demo video from a real QuickLook WPF/WebView2 player panel.

.DESCRIPTION
  Copy into <repo>\Scripts\record-demo.ps1 and adapt:
    - $assemblyName / $script:clips (Sample, SelectedIndex, SettleMs, RecordMs, Timeline);
    - $script:mockFiles for the mock file-manager rows;
    - surface selectors for canvas zoom and drag (#pagCanvas, #canvas, #canvasWrap, #stage canvas);
    - the temporary window.__demo helper only if extra selectors or actions are needed.
  The script captures real panel frames, composes them with Scripts\mock-explorer.ps1
  (mock file manager, Space preview, file switching) and encodes docs/assets/showcase.mp4.
  The file manager is a UI mockup; the preview panel frames are captured from the real plugin.
#>
param(
    [string]$BundleBin = '',
    [string]$Locale = 'zh-CN',
    [int]$Width = 1000,
    [int]$Height = 700,
    [double]$Zoom = 1,
    [int]$Fps = 10,
    [string]$OutDir = '',
    [string]$Sample = '',
    [string]$OutFile = '',
    [switch]$KeepFrames
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$repoRoot = Split-Path -Parent $PSScriptRoot
$binDir = Join-Path $repoRoot 'bin\Release'
$assemblyName = 'QuickLook.Plugin.GalaceanEffectsViewer'
if ($BundleBin) { $binDir = $BundleBin; $assemblyName = 'QuickLook.Plugin.MotionViewer' }
if ([string]::IsNullOrWhiteSpace($OutDir)) { $OutDir = Join-Path $repoRoot 'docs\assets' }
elseif (-not [System.IO.Path]::IsPathRooted($OutDir)) { $OutDir = Join-Path $repoRoot $OutDir }
if ([string]::IsNullOrWhiteSpace($OutFile)) { $OutFile = Join-Path $OutDir 'showcase.mp4' }
elseif (-not [System.IO.Path]::IsPathRooted($OutFile)) { $OutFile = Join-Path $repoRoot $OutFile }

if (-not (Test-Path -LiteralPath (Join-Path $binDir "$assemblyName.dll"))) {
    throw "Build output not found in $binDir. Run Scripts\build.ps1 first."
}
if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) { throw 'ffmpeg was not found on PATH.' }
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$culture = [System.Globalization.CultureInfo]::GetCultureInfo($Locale)
$origTemp = $env:TEMP
$origTmp = $env:TMP
$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("galacean-demo-" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
$framesDir = Join-Path $tempDir 'frames'
New-Item -ItemType Directory -Path $framesDir -Force | Out-Null
$env:TEMP = $tempDir
$env:TMP = $tempDir

$script:frameIndex = 0
$script:totalMs = 0
$script:clips = @(
    @{
        Key = 'find-flower'
        Sample = Join-Path $repoRoot 'Samples\find-flower.zip'
        SelectedIndex = 1
        SettleMs = 1600
        RecordMs = 29800
        Timeline = @(
            @{ At = 900;   Js = "window.__demo && __demo.click('#btnPlayPause')" },
            @{ At = 1900;  Js = "window.__demo && __demo.click('#btnPlayPause')" },
            @{ At = 2600;  Js = "window.__demo && __demo.click('#btnPrevFrame')" },
            @{ At = 3300;  Js = "window.__demo && __demo.click('#btnNextFrame')" },
            @{ At = 4000;  Js = "window.__demo && __demo.click('#btnMeta')" },
            @{ At = 6600;  Js = "window.__demo && __demo.click('#btnMeta')" },
            @{ At = 7300;  Js = "window.__demo && __demo.click('#btnStruct')" },
            @{ At = 9200;  Js = "window.__demo && __demo.setSearch('#structSearch','image')" },
            @{ At = 10900; Js = "window.__demo && __demo.setSearch('#structSearch','')" },
            @{ At = 12000; Js = "window.__demo && __demo.click('#btnStructClose')" },
            @{ At = 12700; Js = "window.__demo && __demo.click('#btnOpts')" },
            @{ At = 14000; Js = "window.__demo && __demo.click('#grpFitMode [data-fit=zoom]')" },
            @{ At = 15300; Js = "window.__demo && __demo.click('#grpFitMode [data-fit=fill]')" },
            @{ At = 16600; Js = "window.__demo && __demo.click('#grpFitMode [data-fit=fit]')" },
            @{ At = 17600; Js = "window.__demo && __demo.click('#btnOpts')" },
            @{ At = 18300; Js = "window.__demo && __demo.click('#btnBg')" },
            @{ At = 19500; Js = "window.__demo && __demo.click('#btnBg')" },
            @{ At = 20700; Js = "window.__demo && __demo.click('#btnBg')" },
            @{ At = 21500; Js = "window.__demo && __demo.click('#btnLoop')" },
            @{ At = 22600; Js = "window.__demo && __demo.click('#btnLoop')" },
            @{ At = 23400; Js = "window.__demo && __demo.wheel('#stage canvas', -100, 7, 160)" },
            @{ At = 25400; Js = "window.__demo && __demo.drag('#stage canvas', -150, 70, 900)" },
            @{ At = 27000; Js = "window.__demo && __demo.drag('#stage canvas', 110, -50, 700)" },
            @{ At = 28400; Js = "window.__demo && __demo.dblclick('#stage canvas')" }
        )
    },
    @{
        Key = 'gradient'
        Sample = Join-Path $repoRoot 'Samples\gradient.json'
        SelectedIndex = 2
        SettleMs = 1400
        RecordMs = 4600
        Timeline = @(
            @{ At = 700;  Js = "window.__demo && __demo.click('#btnPlayPause')" },
            @{ At = 1700; Js = "window.__demo && __demo.click('#btnPlayPause')" },
            @{ At = 2600; Js = "window.__demo && __demo.wheel('#stage canvas', -100, 3, 160)" },
            @{ At = 3700; Js = "window.__demo && __demo.dblclick('#stage canvas')" }
        )
    }
)

if (-not [string]::IsNullOrWhiteSpace($Sample)) {
    if (-not [System.IO.Path]::IsPathRooted($Sample)) { $Sample = Join-Path $repoRoot $Sample }
    $script:clips[0].Sample = $Sample
}

$script:mockFiles = @(
    @{ Name = 'find-flower'; Subtitle = 'Folder · GE scene assets'; Tag = 'DIR' },
    @{ Name = 'find-flower.zip'; Subtitle = 'Galacean Effects · Export Web'; Tag = 'GE' },
    @{ Name = 'gradient.json'; Subtitle = 'Galacean Effects · scene JSON'; Tag = 'GE' }
)

$cursorJs = @'
(function(){
  if (window.__demo) return;
  var st = document.createElement('style');
  st.textContent = '#__demoCursor{position:fixed;left:0;top:0;width:22px;height:22px;z-index:2147483647;pointer-events:none;transform:translate(-100px,-100px);filter:drop-shadow(0 1px 2px rgba(0,0,0,.55));will-change:transform;transform-origin:4px 2px;}#__demoCursor svg{display:block;width:22px;height:22px}.__demoRipple{position:fixed;width:22px;height:22px;margin:-11px 0 0 -11px;border:2px solid rgba(0,140,255,.72);background:rgba(0,140,255,.10);border-radius:50%;z-index:2147483646;pointer-events:none;animation:__demoRip .46s cubic-bezier(.2,.75,.25,1) forwards}@keyframes __demoRip{0%{transform:scale(.25);opacity:.95}70%{opacity:.55}100%{transform:scale(1.9);opacity:0}}';
  document.documentElement.appendChild(st);
  var c = document.createElement('div'); c.id = '__demoCursor';
  c.innerHTML = '<svg viewBox="0 0 24 24"><path d="M4 2l15 9-6.5 1.6L9 19z" fill="#fff" stroke="#000" stroke-width="1.4" stroke-linejoin="round"/></svg>';
  document.documentElement.appendChild(c);
  var posX = Math.round(window.innerWidth * 0.64);
  var posY = Math.round(window.innerHeight * 0.68);
  var pressed = false, moveToken = 0, seed = 20261230;
  function rnd(){ seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; }
  function clamp(v, a, b){ return Math.max(a, Math.min(b, v)); }
  function ease(t){ return t < 0.5 ? 4*t*t*t : 1 - Math.pow(-2*t+2, 3)/2; }
  function paint(){ c.style.transform = 'translate(' + posX.toFixed(1) + 'px,' + posY.toFixed(1) + 'px)' + (pressed ? ' scale(.88)' : ''); }
  paint();
  function animateTo(x, y, dur, done){
    var token = ++moveToken;
    var sx = posX, sy = posY, dx = x - sx, dy = y - sy;
    var dist = Math.sqrt(dx*dx + dy*dy);
    if (dist < 0.8) { posX = x; posY = y; paint(); if (done) done(); return; }
    if (dur == null) dur = clamp(190 + dist * 0.34 + rnd() * 50, 230, 330);
    var nx = -dy / dist, ny = dx / dist;
    var bend = clamp(dist * 0.16, 5, 46) * (0.4 + rnd() * 0.9) * (rnd() < 0.5 ? -1 : 1);
    var c1x = sx + dx * 0.30 + nx * bend, c1y = sy + dy * 0.30 + ny * bend;
    var c2x = sx + dx * 0.68 + nx * bend * 0.55, c2y = sy + dy * 0.68 + ny * bend * 0.55;
    var start = performance.now();
    function step(){
      if (token !== moveToken) return;
      var t = clamp((performance.now() - start) / dur, 0, 1);
      var e = ease(t), mt = 1 - e;
      var bx = mt*mt*mt*sx + 3*mt*mt*e*c1x + 3*mt*e*e*c2x + e*e*e*x;
      var by = mt*mt*mt*sy + 3*mt*mt*e*c1y + 3*mt*e*e*c2y + e*e*e*y;
      var tr = Math.sin(e * Math.PI * 3.1) * 0.8 * Math.sin(e * Math.PI);
      posX = bx + nx * tr; posY = by + ny * tr;
      paint();
      if (t < 1) setTimeout(step, 18);
      else { posX = x; posY = y; paint(); if (done) done(); }
    }
    setTimeout(step, 18);
  }
  function targetPoint(el){
    var r = el.getBoundingClientRect();
    var jx = clamp(r.width * 0.16, 1.5, 5) * (rnd() * 2 - 1);
    var jy = clamp(r.height * 0.14, 1.0, 4) * (rnd() * 2 - 1);
    return { x: r.left + r.width / 2 + jx, y: r.top + r.height / 2 + jy, rect: r };
  }
  window.__demo = {
    moveTo: function(x, y, instant){
      if (instant) { moveToken++; posX = x; posY = y; paint(); }
      else { animateTo(x, y, null, null); }
    },
    ripple: function(x, y){ var r = document.createElement('div'); r.className = '__demoRipple'; r.style.left = x + 'px'; r.style.top = y + 'px'; document.documentElement.appendChild(r); setTimeout(function(){ r.remove(); }, 560); },
    click: function(sel, wait){
      var el = typeof sel === 'string' ? document.querySelector(sel) : sel; if (!el) return false;
      var pt = targetPoint(el), x = pt.x, y = pt.y, self = this;
      var hover = wait == null ? (45 + rnd() * 35) : wait;
      animateTo(x, y, null, function(){
        setTimeout(function(){
          self.ripple(x, y);
          pressed = true; paint();
          setTimeout(function(){ pressed = false; paint(); }, 75);
          el.click();
        }, hover);
      });
      return true;
    },
    setSearch: function(sel, text){
      var el = document.querySelector(sel); if (!el) return false;
      var r = el.getBoundingClientRect();
      var x = r.left + Math.min(46, r.width * 0.28) + (rnd() * 4 - 2);
      var y = r.top + r.height / 2 + (rnd() * 4 - 2);
      var self = this;
      animateTo(x, y, null, function(){
        setTimeout(function(){
          self.ripple(x, y);
          el.focus();
          var cur = el.value || '';
          if (!text && cur.length) {
            function erase(){
              cur = cur.slice(0, -1); el.value = cur;
              el.dispatchEvent(new Event('input', {bubbles:true}));
              if (cur.length) setTimeout(erase, 38 + rnd() * 22);
            }
            erase();
          } else {
            el.value = ''; el.dispatchEvent(new Event('input', {bubbles:true}));
            var i = 0;
            function type(){
              if (i >= text.length) return;
              el.value += text.charAt(i++);
              el.dispatchEvent(new Event('input', {bubbles:true}));
              setTimeout(type, 55 + rnd() * 65);
            }
            type();
          }
        }, 45 + rnd() * 25);
      });
      return true;
    },
    drag: function(sel, dx, dy, ms){
      var el = typeof sel === 'string' ? document.querySelector(sel) : sel; if (!el) return false;
      var pt = targetPoint(el), x = pt.x, y = pt.y;
      var dur = ms || 800, self = this;
      animateTo(x, y, null, function(){
        setTimeout(function(){
          self.ripple(x, y);
          pressed = true; paint();
          el.dispatchEvent(new MouseEvent('mousedown', {bubbles:true, cancelable:true, view:window, button:0, buttons:1, clientX:x, clientY:y}));
          var dist = Math.sqrt(dx*dx + dy*dy); if (dist < 1) dist = 1;
          var nx = -dy / dist, ny = dx / dist;
          var bend = clamp(dist * 0.06, 2, 12) * (rnd() < 0.5 ? -1 : 1);
          var c1x = x + dx * 0.36 + nx * bend, c1y = y + dy * 0.36 + ny * bend;
          var c2x = x + dx * 0.70 + nx * bend * 0.45, c2y = y + dy * 0.70 + ny * bend * 0.45;
          var start = performance.now();
          function step(){
            var t = clamp((performance.now() - start) / dur, 0, 1);
            var e = t * t * (3 - 2 * t), mt = 1 - e;
            var cx = mt*mt*mt*x + 3*mt*mt*e*c1x + 3*mt*e*e*c2x + e*e*e*(x + dx);
            var cy = mt*mt*mt*y + 3*mt*mt*e*c1y + 3*mt*e*e*c2y + e*e*e*(y + dy);
            posX = cx; posY = cy; paint();
            document.dispatchEvent(new MouseEvent('mousemove', {bubbles:true, cancelable:true, view:window, button:0, buttons:1, clientX:cx, clientY:cy}));
            if (t < 1) setTimeout(step, 16);
            else setTimeout(function(){
              pressed = false; paint();
              document.dispatchEvent(new MouseEvent('mouseup', {bubbles:true, cancelable:true, view:window, button:0, buttons:0, clientX:cx, clientY:cy}));
            }, 85);
          }
          setTimeout(step, 45);
        }, 50 + rnd() * 25);
      });
      return true;
    },
    wheel: function(sel, deltaY, count, gap){
      var el = typeof sel === 'string' ? document.querySelector(sel) : sel; if (!el) return false;
      var pt = targetPoint(el), x = pt.x, y = pt.y;
      var self = this, n = count || 1, g = gap || 180;
      animateTo(x, y, 250, function(){
        setTimeout(function(){
          var i = 0;
          function step(){
            if (i === 0) self.ripple(x, y);
            el.dispatchEvent(new WheelEvent('wheel', {bubbles:true, cancelable:true, view:window, deltaY:deltaY, ctrlKey:true, clientX:x, clientY:y}));
            i++;
            if (i < n) setTimeout(step, Math.max(90, g * (0.88 + rnd() * 0.24)));
          }
          step();
        }, 45 + rnd() * 20);
      });
      return true;
    },
    dblclick: function(sel){
      var el = typeof sel === 'string' ? document.querySelector(sel) : sel; if (!el) return false;
      var pt = targetPoint(el), x = pt.x, y = pt.y, self = this;
      animateTo(x, y, null, function(){
        setTimeout(function(){
          self.ripple(x, y);
          el.dispatchEvent(new MouseEvent('dblclick', {bubbles:true, cancelable:true, view:window, button:0, clientX:x, clientY:y}));
          pressed = true; paint();
          setTimeout(function(){ pressed = false; paint(); }, 65);
          setTimeout(function(){ pressed = true; paint(); setTimeout(function(){ pressed = false; paint(); }, 65); }, 95);
        }, 45 + rnd() * 25);
      });
      return true;
    }
  };
})();
'@

function Invoke-Clip([hashtable]$clip, [int]$clipNumber) {
    $startFrame = $script:frameIndex
    $script:errMsg = $null
    $script:loaded = $false
    $script:recording = $false
    $script:finished = $false
    $script:frameBusy = $false
    $script:frameStream = $null
    $script:nextCaptureAt = 0
    $script:nextAction = 0
    $script:sw = New-Object System.Diagnostics.Stopwatch
    $script:timeline = @($clip.Timeline)
    $script:recordMs = [int]$clip.RecordMs
    $settleMs = [int]$clip.SettleMs

    $ctx = New-Object QuickLook.Common.Plugin.ContextObject
    $ctx.Theme = [QuickLook.Common.Plugin.Themes]::Dark
    $plugin = New-Object "$assemblyName.Plugin"
    $plugin.Init()
    if (-not $plugin.CanHandle($clip.Sample)) { throw "Plugin.CanHandle returned false for $($clip.Sample)" }
    $plugin.Prepare($clip.Sample, $ctx)
    $plugin.View($clip.Sample, $ctx)
    $panel = $ctx.ViewerContent

    $script:wv = $panel.FindName('WebView')
    $script:loadingPanel = $panel.FindName('LoadingPanel')
    $script:win = New-Object System.Windows.Window
    $script:win.Title = "GalaceanEffectsViewer Demo Recorder - $($clip.Key)"
    $script:win.Width = $Width + 14
    $script:win.Height = $Height + 14
    $script:win.WindowStyle = 'None'
    $script:win.ShowInTaskbar = $false
    $script:win.ShowActivated = $false
    $script:win.Opacity = 0.01
    $script:win.Left = -32000
    $script:win.Top = -32000
    $script:win.Content = $panel

    $script:stepTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:stepTimer.Interval = [TimeSpan]::FromMilliseconds(15)
    $script:stepTimer.Add_Tick({
        try {
            if (-not $script:recording) { return }
            $elapsed = $script:sw.ElapsedMilliseconds
            while ($script:nextAction -lt $script:timeline.Count -and $elapsed -ge $script:timeline[$script:nextAction].At) {
                $js = $script:timeline[$script:nextAction].Js
                $script:nextAction++
                $script:wv.CoreWebView2.ExecuteScriptAsync($js) | Out-Null
            }
            if (-not $script:frameBusy -and $elapsed -ge $script:nextCaptureAt -and $elapsed -lt $script:recordMs) {
                $script:nextCaptureAt = $elapsed + [int](1000 / $Fps)
                $path = Join-Path $framesDir ("frame_{0:D5}.jpg" -f $script:frameIndex)
                $script:frameIndex++
                $script:frameBusy = $true
                $script:frameStream = [System.IO.File]::Open($path, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::ReadWrite)
                $task = $script:wv.CoreWebView2.CapturePreviewAsync([Microsoft.Web.WebView2.Core.CoreWebView2CapturePreviewImageFormat]::Jpeg, $script:frameStream)
                $task.GetAwaiter().OnCompleted([Action]{
                    try { if ($script:frameStream) { $script:frameStream.Dispose() } } catch {}
                    $script:frameStream = $null
                    $script:frameBusy = $false
                })
            }
            if ($elapsed -ge $script:recordMs -and -not $script:frameBusy) {
                $script:finished = $true
                $script:stepTimer.Stop()
                $script:win.Close()
            }
        } catch {
            $script:errMsg = $_.Exception.Message
            $script:stepTimer.Stop()
            $script:win.Close()
        }
    })

    $script:wv.add_CoreWebView2InitializationCompleted({
        param($s, $e)
        if (-not $e.IsSuccess) { $script:errMsg = 'WebView2 initialization failed'; $script:win.Close(); return }
        try { $script:wv.ZoomFactor = $Zoom } catch {}
        $script:wv.CoreWebView2.add_WebMessageReceived({
            param($s2, $e2)
            $raw = $e2.WebMessageAsJson
            if ($raw -match '"type"\s*:\s*"error"') { $script:errMsg = $raw; $script:win.Close(); return }
            if ($raw -match '"type"\s*:\s*"loaded"' -and -not $script:loaded) {
                if ($script:loadingPanel) { $script:loadingPanel.Visibility = [System.Windows.Visibility]::Collapsed }
                $script:loaded = $true
                $script:wv.CoreWebView2.ExecuteScriptAsync($cursorJs) | Out-Null
                $script:warmTimer = New-Object System.Windows.Threading.DispatcherTimer
                $script:warmTimer.Interval = [TimeSpan]::FromMilliseconds($settleMs)
                $script:warmTimer.Add_Tick({
                    $script:warmTimer.Stop()
                    $script:recording = $true
                    $script:sw.Start()
                    $script:stepTimer.Start()
                })
                $script:warmTimer.Start()
            }
        })
    })

    $timeoutTimer = New-Object System.Windows.Threading.DispatcherTimer
    $timeoutTimer.Interval = [TimeSpan]::FromSeconds(45)
    $timeoutTimer.Add_Tick({
        $timeoutTimer.Stop()
        if (-not $script:finished) {
            if (-not $script:loaded) { Write-Host "Panel never received loaded message ($($clip.Key))." -ForegroundColor Yellow }
            $script:errMsg = "Demo recording timed out ($($clip.Key))"
            $script:win.Close()
        }
    })
    $timeoutTimer.Start()
    $script:win.ShowDialog() | Out-Null
    $timeoutTimer.Stop()
    $plugin.Cleanup()
    $script:win = $null

    if ($script:errMsg) { throw $script:errMsg }
    if (-not $script:loaded) { throw "Panel never loaded: $($clip.Key)" }
    $script:totalMs += [Math]::Max(1, $script:sw.ElapsedMilliseconds)
    $clip.StartIndex = $startFrame
    $clip.FrameCount = $script:frameIndex - $startFrame
    Write-Host ("PASS  clip {0} ({1}) frames={2}" -f $clipNumber, $clip.Key, $clip.FrameCount) -ForegroundColor Green
}

try {
    [System.Reflection.Assembly]::LoadFrom((Join-Path $binDir 'QuickLook.Common.dll')) | Out-Null
    [System.Reflection.Assembly]::LoadFrom((Join-Path $binDir 'Microsoft.Web.WebView2.Core.dll')) | Out-Null
    [System.Reflection.Assembly]::LoadFrom((Join-Path $binDir 'Microsoft.Web.WebView2.Wpf.dll')) | Out-Null
    [System.Reflection.Assembly]::LoadFrom((Join-Path $binDir "$assemblyName.dll")) | Out-Null

    [System.Threading.Thread]::CurrentThread.CurrentUICulture = $culture
    [System.Threading.Thread]::CurrentThread.CurrentCulture = $culture

    $clipNumber = 0
    foreach ($clip in $script:clips) {
        if (-not (Test-Path -LiteralPath $clip.Sample)) { throw "Sample not found: $($clip.Sample)" }
        $clip.Sample = (Resolve-Path -LiteralPath $clip.Sample).Path
        $clipNumber++
        Invoke-Clip -clip $clip -clipNumber $clipNumber
    }

    $frames = @(Get-ChildItem -LiteralPath $framesDir -Filter 'frame_*.jpg' | Sort-Object Name)
    if ($frames.Count -lt 40) { throw "Too few frames captured: $($frames.Count)" }
    $actualFps = [Math]::Round($frames.Count / ($script:totalMs / 1000.0), 3)
    Write-Host ("Captured {0} frames in {1} ms ({2} fps)" -f $frames.Count, $script:totalMs, $actualFps)

    . (Join-Path $PSScriptRoot 'mock-explorer.ps1')
    $composedDir = Join-Path $tempDir 'composed'
    $composedCount = Compose-MockFileManagerFrames -FramesDir $framesDir -Clips $script:clips -Files $script:mockFiles -OutDir $composedDir -Fps $actualFps -Locale $Locale

    $pattern = Join-Path $composedDir 'frame_%05d.jpg'
    & ffmpeg -y -hide_banner -loglevel error -framerate $actualFps -i $pattern -vf "scale=out_range=tv,format=yuv420p" -c:v libx264 -preset medium -crf 20 -movflags +faststart -an $OutFile
    if ($LASTEXITCODE -ne 0) { throw 'ffmpeg encoding failed.' }
    $size = (Get-Item -LiteralPath $OutFile).Length
    if ($size -lt 50000) { throw "Encoded video is unexpectedly small: $size bytes" }
    Write-Host ("Wrote {0} ({1:N0} bytes, {2} composed frames)" -f $OutFile, $size, $composedCount)
} catch {
    Write-Host ("FAIL  " + $_.Exception.Message) -ForegroundColor Red
    if ($_.ScriptStackTrace) { Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray }
    exit 1
} finally {
    $env:TEMP = $origTemp
    $env:TMP = $origTmp
    if ($tempDir -and (Test-Path -LiteralPath $tempDir)) {
        if ($KeepFrames) { Write-Host "Frames kept at $framesDir" } else { Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
exit 0