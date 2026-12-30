<#
.SYNOPSIS
  Composes captured WebView2 player frames into a demo video frame sequence with a
  Windows 11 File Explorer mockup (selection, cursor, Space keycap, file switching).

.DESCRIPTION
  The File Explorer window is a UI mockup drawn by this script. When Space is pressed,
  the real plugin panel frames captured by record-demo.ps1 appear as a floating preview
  window over the Explorer window. Output frames are written as frame_00000.jpg ... to OutDir.
#>
function Compose-MockFileManagerFrames {
    param(
        [Parameter(Mandatory=$true)][string]$FramesDir,
        [Parameter(Mandatory=$true)][object[]]$Clips,
        [Parameter(Mandatory=$true)][object[]]$Files,
        [Parameter(Mandatory=$true)][string]$OutDir,
        [double]$Fps = 10,
        [string]$Locale = 'zh-CN'
    )

    Add-Type -AssemblyName System.Drawing
    if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
    Get-ChildItem -LiteralPath $OutDir -Filter 'frame_*.jpg' -ErrorAction SilentlyContinue | Remove-Item -Force

    $isZh = $Locale -like 'zh*'
    $uiFont = if ($isZh) { 'Microsoft YaHei UI' } else { 'Segoe UI' }
    $W = 2000; $H = 1124
    $WinX = 12; $WinY = 12; $WinW = 1976; $WinH = 1101
    $RowX = 240; $RowW = $WinW - 244; $RowH = 40; $RowStep = 44; $RowY0 = 190
    $ColDateX = 860; $ColTypeX = 1240; $ColSizeRight = $WinX + $WinW - 86
    $PrevW = 1000; $PrevH = 700
    $PrevX = [int](($W - $PrevW) / 2); $PrevY = [int](($H - $PrevH) / 2)

    function New-RoundPath([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
        $p = New-Object System.Drawing.Drawing2D.GraphicsPath
        $d = $r * 2
        if ($d -gt $w) { $d = $w }
        if ($d -gt $h) { $d = $h }
        $p.AddArc($x, $y, $d, $d, 180, 90)
        $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
        $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
        $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
        $p.CloseFigure()
        return $p
    }
    function New-Color([int]$r, [int]$g, [int]$b) { return [System.Drawing.Color]::FromArgb($r, $g, $b) }
    function New-Brush([System.Drawing.Color]$c) { return New-Object System.Drawing.SolidBrush($c) }
    function New-Pen([System.Drawing.Color]$c, [single]$w) { return New-Object System.Drawing.Pen($c, $w) }

    function Get-LocalText([string]$zh, [string]$en) {
        if ($isZh) { return $zh }
        return $en
    }

    function Draw-VectorGlyph($g, [string]$kind, [single]$x, [single]$y, [single]$s, [System.Drawing.Color]$color) {
        $pen = New-Pen $color 1.35
        $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
        $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
        $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
        $brush = New-Brush $color
        switch ($kind) {
            'home' {
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF($x, ($y + $s * 0.44))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.5), $y)),
                    (New-Object System.Drawing.PointF(($x + $s), ($y + $s * 0.44)))
                ))
                $g.DrawRectangle($pen, ($x + $s * 0.16), ($y + $s * 0.42), ($s * 0.68), ($s * 0.52))
            }
            'gallery' {
                $g.DrawRectangle($pen, ($x + $s * 0.06), ($y + $s * 0.12), ($s * 0.88), ($s * 0.76))
                $g.FillEllipse($brush, ($x + $s * 0.24), ($y + $s * 0.30), ($s * 0.16), ($s * 0.16))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.10), ($y + $s * 0.80))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.40), ($y + $s * 0.52))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.62), ($y + $s * 0.68))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.78), ($y + $s * 0.50))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.94), ($y + $s * 0.66)))
                ))
            }
            'cloud' {
                $g.FillEllipse($brush, ($x + $s * 0.04), ($y + $s * 0.42), ($s * 0.48), ($s * 0.42))
                $g.FillEllipse($brush, ($x + $s * 0.22), ($y + $s * 0.18), ($s * 0.48), ($s * 0.56))
                $g.FillEllipse($brush, ($x + $s * 0.50), ($y + $s * 0.36), ($s * 0.44), ($s * 0.46))
                $g.FillRectangle($brush, ($x + $s * 0.18), ($y + $s * 0.58), ($s * 0.68), ($s * 0.28))
            }
            'pc' {
                $g.DrawRectangle($pen, ($x + $s * 0.04), ($y + $s * 0.12), ($s * 0.92), ($s * 0.58))
                $g.DrawLine($pen, ($x + $s * 0.5), ($y + $s * 0.70), ($x + $s * 0.5), ($y + $s * 0.88))
                $g.DrawLine($pen, ($x + $s * 0.26), ($y + $s * 0.88), ($x + $s * 0.74), ($y + $s * 0.88))
            }
            'desktop' {
                $g.DrawRectangle($pen, ($x + $s * 0.08), ($y + $s * 0.04), ($s * 0.78), ($s * 0.64))
                $g.DrawLine($pen, ($x + $s * 0.47), ($y + $s * 0.68), ($x + $s * 0.47), ($y + $s * 0.86))
                $g.DrawLine($pen, ($x + $s * 0.24), ($y + $s * 0.86), ($x + $s * 0.70), ($y + $s * 0.86))
            }
            'download' {
                $g.DrawLine($pen, ($x + $s * 0.5), ($y + $s * 0.10), ($x + $s * 0.5), ($y + $s * 0.64))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.28), ($y + $s * 0.44))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.5), ($y + $s * 0.66))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.72), ($y + $s * 0.44)))
                ))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.14), ($y + $s * 0.68))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.14), ($y + $s * 0.88))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.86), ($y + $s * 0.88))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.86), ($y + $s * 0.68)))
                ))
            }
            'doc' {
                $g.DrawRectangle($pen, ($x + $s * 0.20), ($y + $s * 0.06), ($s * 0.60), ($s * 0.88))
                $g.DrawLine($pen, ($x + $s * 0.34), ($y + $s * 0.34), ($x + $s * 0.68), ($y + $s * 0.34))
                $g.DrawLine($pen, ($x + $s * 0.34), ($y + $s * 0.52), ($x + $s * 0.68), ($y + $s * 0.52))
                $g.DrawLine($pen, ($x + $s * 0.34), ($y + $s * 0.70), ($x + $s * 0.58), ($y + $s * 0.70))
            }
            'image' {
                $g.DrawRectangle($pen, ($x + $s * 0.06), ($y + $s * 0.14), ($s * 0.88), ($s * 0.72))
                $g.FillEllipse($brush, ($x + $s * 0.24), ($y + $s * 0.30), ($s * 0.16), ($s * 0.16))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.12), ($y + $s * 0.78))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.40), ($y + $s * 0.52))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.62), ($y + $s * 0.68))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.78), ($y + $s * 0.50))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.94), ($y + $s * 0.66)))
                ))
            }
            'music' {
                $g.DrawLine($pen, ($x + $s * 0.62), ($y + $s * 0.12), ($x + $s * 0.62), ($y + $s * 0.68))
                $g.DrawLine($pen, ($x + $s * 0.62), ($y + $s * 0.12), ($x + $s * 0.88), ($y + $s * 0.20))
                $g.FillEllipse($brush, ($x + $s * 0.32), ($y + $s * 0.62), ($s * 0.30), ($s * 0.24))
            }
            'video' {
                $g.DrawRectangle($pen, ($x + $s * 0.06), ($y + $s * 0.20), ($s * 0.88), ($s * 0.60))
                $g.FillPolygon($brush, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.40), ($y + $s * 0.34))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.40), ($y + $s * 0.66))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.68), ($y + $s * 0.50)))
                ))
            }
            'drive' {
                $g.DrawRectangle($pen, ($x + $s * 0.06), ($y + $s * 0.30), ($s * 0.88), ($s * 0.40))
                $g.DrawLine($pen, ($x + $s * 0.16), ($y + $s * 0.44), ($x + $s * 0.44), ($y + $s * 0.44))
                $g.FillEllipse($brush, ($x + $s * 0.72), ($y + $s * 0.44), ($s * 0.10), ($s * 0.10))
            }
            'network' {
                $g.DrawEllipse($pen, ($x + $s * 0.12), ($y + $s * 0.12), ($s * 0.76), ($s * 0.76))
                $g.DrawLine($pen, ($x + $s * 0.12), ($y + $s * 0.50), ($x + $s * 0.88), ($y + $s * 0.50))
                $g.DrawEllipse($pen, ($x + $s * 0.30), ($y + $s * 0.12), ($s * 0.40), ($s * 0.76))
            }
            'chevron-down' {
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.24), ($y + $s * 0.36))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.5), ($y + $s * 0.64))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.76), ($y + $s * 0.36)))
                ))
            }
            'chevron-right' {
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.36), ($y + $s * 0.24))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.64), ($y + $s * 0.5))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.36), ($y + $s * 0.76)))
                ))
            }
            'back' {
                $g.DrawLine($pen, ($x + $s * 0.82), ($y + $s * 0.5), ($x + $s * 0.18), ($y + $s * 0.5))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.46), ($y + $s * 0.22))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.16), ($y + $s * 0.5))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.46), ($y + $s * 0.78)))
                ))
            }
            'forward' {
                $g.DrawLine($pen, ($x + $s * 0.18), ($y + $s * 0.5), ($x + $s * 0.82), ($y + $s * 0.5))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.54), ($y + $s * 0.22))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.84), ($y + $s * 0.5))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.54), ($y + $s * 0.78)))
                ))
            }
            'up' {
                $g.DrawLine($pen, ($x + $s * 0.5), ($y + $s * 0.82), ($x + $s * 0.5), ($y + $s * 0.18))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.22), ($y + $s * 0.46))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.5), ($y + $s * 0.16))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.78), ($y + $s * 0.46)))
                ))
            }
            'refresh' {
                $g.DrawArc($pen, ($x + $s * 0.12), ($y + $s * 0.12), ($s * 0.76), ($s * 0.76), 35, 290)
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.56), ($y + $s * 0.08))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.82), ($y + $s * 0.20))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.66), ($y + $s * 0.42)))
                ))
            }
            'search' {
                $g.DrawEllipse($pen, ($x + $s * 0.12), ($y + $s * 0.12), ($s * 0.54), ($s * 0.54))
                $g.DrawLine($pen, ($x + $s * 0.60), ($y + $s * 0.60), ($x + $s * 0.90), ($y + $s * 0.90))
            }
            'plus' {
                $g.DrawLine($pen, ($x + $s * 0.5), ($y + $s * 0.18), ($x + $s * 0.5), ($y + $s * 0.82))
                $g.DrawLine($pen, ($x + $s * 0.18), ($y + $s * 0.5), ($x + $s * 0.82), ($y + $s * 0.5))
            }
            'cut' {
                $g.DrawEllipse($pen, ($x + $s * 0.08), ($y + $s * 0.58), ($s * 0.34), ($s * 0.34))
                $g.DrawEllipse($pen, ($x + $s * 0.58), ($y + $s * 0.58), ($s * 0.34), ($s * 0.34))
                $g.DrawLine($pen, ($x + $s * 0.32), ($y + $s * 0.62), ($x + $s * 0.78), ($y + $s * 0.10))
                $g.DrawLine($pen, ($x + $s * 0.68), ($y + $s * 0.62), ($x + $s * 0.22), ($y + $s * 0.10))
            }
            'copy' {
                $g.DrawRectangle($pen, ($x + $s * 0.30), ($y + $s * 0.30), ($s * 0.58), ($s * 0.58))
                $g.DrawRectangle($pen, ($x + $s * 0.12), ($y + $s * 0.12), ($s * 0.58), ($s * 0.58))
            }
            'paste' {
                $g.DrawRectangle($pen, ($x + $s * 0.18), ($y + $s * 0.20), ($s * 0.64), ($s * 0.72))
                $g.DrawRectangle($pen, ($x + $s * 0.34), ($y + $s * 0.08), ($s * 0.32), ($s * 0.22))
            }
            'rename' {
                $g.DrawLine($pen, ($x + $s * 0.22), ($y + $s * 0.84), ($x + $s * 0.78), ($y + $s * 0.84))
                $g.DrawLine($pen, ($x + $s * 0.32), ($y + $s * 0.64), ($x + $s * 0.32), ($y + $s * 0.34))
                $g.DrawLine($pen, ($x + $s * 0.24), ($y + $s * 0.34), ($x + $s * 0.40), ($y + $s * 0.34))
                $g.DrawLine($pen, ($x + $s * 0.24), ($y + $s * 0.64), ($x + $s * 0.40), ($y + $s * 0.64))
                $g.DrawLine($pen, ($x + $s * 0.48), ($y + $s * 0.52), ($x + $s * 0.84), ($y + $s * 0.16))
                $g.DrawLine($pen, ($x + $s * 0.48), ($y + $s * 0.52), ($x + $s * 0.66), ($y + $s * 0.66))
            }
            'share' {
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.50), ($y + $s * 0.10))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.84), ($y + $s * 0.38))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.50), ($y + $s * 0.66)))
                ))
                $g.DrawLine($pen, ($x + $s * 0.50), ($y + $s * 0.38), ($x + $s * 0.18), ($y + $s * 0.38))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.18), ($y + $s * 0.38))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.18), ($y + $s * 0.78))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.62), ($y + $s * 0.78))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.62), ($y + $s * 0.66)))
                ))
            }
            'delete' {
                $g.DrawLine($pen, ($x + $s * 0.18), ($y + $s * 0.24), ($x + $s * 0.82), ($y + $s * 0.24))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.36), ($y + $s * 0.12))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.64), ($y + $s * 0.12))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.70), ($y + $s * 0.24))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.30), ($y + $s * 0.24)))
                ))
                $g.DrawRectangle($pen, ($x + $s * 0.28), ($y + $s * 0.34), ($s * 0.44), ($s * 0.54))
                $g.DrawLine($pen, ($x + $s * 0.42), ($y + $s * 0.46), ($x + $s * 0.42), ($y + $s * 0.74))
                $g.DrawLine($pen, ($x + $s * 0.58), ($y + $s * 0.46), ($x + $s * 0.58), ($y + $s * 0.74))
            }
            'sort' {
                $g.DrawLine($pen, ($x + $s * 0.32), ($y + $s * 0.18), ($x + $s * 0.32), ($y + $s * 0.82))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.14), ($y + $s * 0.38))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.32), ($y + $s * 0.16))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.50), ($y + $s * 0.38)))
                ))
                $g.DrawLine($pen, ($x + $s * 0.68), ($y + $s * 0.18), ($x + $s * 0.68), ($y + $s * 0.82))
                $g.DrawLines($pen, [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(($x + $s * 0.50), ($y + $s * 0.62))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.68), ($y + $s * 0.84))),
                    (New-Object System.Drawing.PointF(($x + $s * 0.86), ($y + $s * 0.62)))
                ))
            }
            'view' {
                $g.DrawRectangle($pen, ($x + $s * 0.12), ($y + $s * 0.12), ($s * 0.30), ($s * 0.30))
                $g.DrawRectangle($pen, ($x + $s * 0.58), ($y + $s * 0.12), ($s * 0.30), ($s * 0.30))
                $g.DrawRectangle($pen, ($x + $s * 0.12), ($y + $s * 0.58), ($s * 0.30), ($s * 0.30))
                $g.DrawRectangle($pen, ($x + $s * 0.58), ($y + $s * 0.58), ($s * 0.30), ($s * 0.30))
            }
            'more' {
                $g.FillEllipse($brush, ($x + $s * 0.10), ($y + $s * 0.40), ($s * 0.18), ($s * 0.18))
                $g.FillEllipse($brush, ($x + $s * 0.41), ($y + $s * 0.40), ($s * 0.18), ($s * 0.18))
                $g.FillEllipse($brush, ($x + $s * 0.72), ($y + $s * 0.40), ($s * 0.18), ($s * 0.18))
            }
            'close' {
                $g.DrawLine($pen, ($x + $s * 0.22), ($y + $s * 0.22), ($x + $s * 0.78), ($y + $s * 0.78))
                $g.DrawLine($pen, ($x + $s * 0.78), ($y + $s * 0.22), ($x + $s * 0.22), ($y + $s * 0.78))
            }
            'minimize' {
                $g.DrawLine($pen, ($x + $s * 0.20), ($y + $s * 0.52), ($x + $s * 0.80), ($y + $s * 0.52))
            }
            'maximize' {
                $g.DrawRectangle($pen, ($x + $s * 0.20), ($y + $s * 0.20), ($s * 0.60), ($s * 0.60))
            }
        }
        $pen.Dispose(); $brush.Dispose()
    }

    $titleFolderText = 'Samples'
    $countText = Get-LocalText ("$($Files.Count) 个项目") ("$($Files.Count) items")
    $watermarkText = Get-LocalText '模拟文件资源管理器 · 预览面板为真实插件抓帧' 'Mock File Explorer · preview is real plugin capture'
    $searchText = Get-LocalText '搜索 Samples' 'Search Samples'
    $addrPC = Get-LocalText '此电脑' 'This PC'
    $addrDocs = Get-LocalText '文档' 'Documents'
    $newText = Get-LocalText '新建' 'New'
    $cutText = Get-LocalText '剪切' 'Cut'
    $copyText = Get-LocalText '复制' 'Copy'
    $pasteText = Get-LocalText '粘贴' 'Paste'
    $renameText = Get-LocalText '重命名' 'Rename'
    $shareText = Get-LocalText '共享' 'Share'
    $deleteText = Get-LocalText '删除' 'Delete'
    $sortText = Get-LocalText '排序' 'Sort'
    $viewText = Get-LocalText '查看' 'View'
    $colName = Get-LocalText '名称' 'Name'
    $colDate = Get-LocalText '修改日期' 'Date modified'
    $colType = Get-LocalText '类型' 'Type'
    $colSize = Get-LocalText '大小' 'Size'
    $hintOpen = Get-LocalText '按 Space 预览' 'Press Space to preview'
    $hintClose = Get-LocalText '按 Space 关闭' 'Press Space to close'
    $selectedWord = Get-LocalText '已选中' 'selected'

    $fTab = New-Object System.Drawing.Font($uiFont, 10.5, [System.Drawing.FontStyle]::Bold)
    $fBread = New-Object System.Drawing.Font($uiFont, 9.5)
    $fBreadBold = New-Object System.Drawing.Font($uiFont, 9.5, [System.Drawing.FontStyle]::Bold)
    $fCmd = New-Object System.Drawing.Font($uiFont, 9.5)
    $fNav = New-Object System.Drawing.Font($uiFont, 9.5)
    $fNavBold = New-Object System.Drawing.Font($uiFont, 9.5, [System.Drawing.FontStyle]::Bold)
    $fHeader = New-Object System.Drawing.Font($uiFont, 9)
    $fName = New-Object System.Drawing.Font($uiFont, 10.5)
    $fMeta = New-Object System.Drawing.Font($uiFont, 9.5)
    $fSmall = New-Object System.Drawing.Font($uiFont, 8.5)
    $fTag = New-Object System.Drawing.Font('Segoe UI', 6.2, [System.Drawing.FontStyle]::Bold)
    $fKey = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
    $fPlus = New-Object System.Drawing.Font('Segoe UI', 18)

    $cDesktop1 = New-Color 33 80 145
    $cDesktop2 = New-Color 9 24 52
    $cWin = New-Color 250 251 253
    $cWinBorder = New-Color 188 199 214
    $cTitle = New-Color 232 238 247
    $cTab = New-Color 249 251 254
    $cLine = New-Color 218 225 235
    $cText = New-Color 31 35 40
    $cMuted = New-Color 94 103 115
    $cAccent = New-Color 0 120 212
    $cSelect = New-Color 204 226 244
    $cSelectBorder = New-Color 156 199 238
    $cNavBg = New-Color 247 249 252
    $cCard = New-Color 255 255 255

    function Get-FileColor([string]$tag) {
        switch ($tag) {
            'PAG' { return (New-Color 37 99 235) }
            'SVGA' { return (New-Color 16 185 129) }
            'VAP' { return (New-Color 219 39 119) }
            'GE' { return (New-Color 245 158 11) }
            'DIR' { return (New-Color 246 193 68) }
            default { return (New-Color 100 116 139) }
        }
    }

    function Get-FileTypeLabel($file) {
        $tag = [string]$file.Tag
        $name = [string]$file.Name
        $lower = $name.ToLowerInvariant()
        if ($tag -eq 'DIR') { return (Get-LocalText '文件夹' 'File folder') }
        if ($lower.EndsWith('.zip')) { return (Get-LocalText '压缩(zipped)文件夹' 'Compressed (zipped) folder') }
        if ($lower.EndsWith('.json')) { return (Get-LocalText 'Galacean Effects 场景' 'Galacean Effects scene') }
        if ($lower.EndsWith('.pag')) { return (Get-LocalText 'PAG 动画' 'PAG animation') }
        if ($lower.EndsWith('.svga')) { return (Get-LocalText 'SVGA 动画' 'SVGA animation') }
        if ($lower.EndsWith('.mp4')) { return (Get-LocalText 'Alpha 视频' 'Alpha video') }
        return [string]$file.Subtitle
    }

    function Get-FileSizeLabel($file) {
        $tag = [string]$file.Tag
        $name = ([string]$file.Name).ToLowerInvariant()
        if ($tag -eq 'DIR') { return '' }
        if ($name.EndsWith('.pag')) { return '28 KB' }
        if ($name.EndsWith('.svga')) { return '64 KB' }
        if ($name.EndsWith('.mp4')) { return '216 KB' }
        if ($name.EndsWith('.zip')) { return '1,248 KB' }
        if ($name.EndsWith('.json')) { return '4 KB' }
        return '12 KB'
    }

    function Get-FileDateLabel([int]$idx) {
        $dates = @('2026/12/30 11:42', '2026/12/30 11:39', '2026/12/30 11:36', '2026/12/30 11:33')
        return $dates[$idx % $dates.Count]
    }

    function Draw-MiniFolder($g, [single]$x, [single]$y) {
        $fb = New-Brush (New-Color 246 193 68)
        $fb2 = New-Brush (New-Color 252 208 88)
        $fp = New-RoundPath ($x + 1) ($y + 1) 8 4 1
        $g.FillPath($fb2, $fp)
        $fp.Dispose()
        $body = New-RoundPath $x ($y + 4) 16 11 2
        $g.FillPath($fb, $body)
        $body.Dispose()
        $fb2.Dispose(); $fb.Dispose()
    }

    function Draw-FileIcon($g, $file, [single]$x, [single]$y) {
        $tag = [string]$file.Tag
        if ($tag -eq 'DIR') {
            $folderColor = New-Color 246 193 68
            $folderBorder = New-Color 218 166 38
            $fb = New-Brush $folderColor
            $fp = New-RoundPath ($x + 1) ($y + 3) 13 6 2
            $fb2 = New-Brush (New-Color 252 208 88)
            $g.FillPath($fb2, $fp)
            $fb2.Dispose(); $fp.Dispose()
            $body = New-RoundPath $x ($y + 7) 28 20 3
            $g.FillPath($fb, $body)
            $pen = New-Pen $folderBorder 1
            $g.DrawPath($pen, $body)
            $pen.Dispose(); $fb.Dispose(); $body.Dispose()
            return
        }
        $page = New-Object System.Drawing.Drawing2D.GraphicsPath
        $fold = 7
        $page.AddLine($x + 3, $y, $x + 21, $y)
        $page.AddLine($x + 28, $y + 7, $x + 28, $y + 28)
        $page.AddLine($x + 24, $y + 32, $x + 4, $y + 32)
        $page.AddLine($x, $y + 28, $x, $y + 4)
        $page.CloseFigure()
        $pb = New-Brush (New-Color 255 255 255)
        $pp = New-Pen (New-Color 150 165 183) 1.1
        $g.FillPath($pb, $page)
        $g.DrawPath($pp, $page)
        $g.DrawLines($pp, [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF(($x + 21), ($y + 1))),
            (New-Object System.Drawing.PointF(($x + 21), ($y + 8))),
            (New-Object System.Drawing.PointF(($x + 27), ($y + 8)))
        ))
        $pb.Dispose(); $pp.Dispose(); $page.Dispose()

        $color = Get-FileColor $tag
        $band = New-Object System.Drawing.RectangleF(($x + 1), ($y + 21), 26, 10)
        $bandBrush = New-Brush $color
        $g.FillRectangle($bandBrush, $band)
        $bandBrush.Dispose()
        $sf = New-Object System.Drawing.StringFormat
        $sf.Alignment = [System.Drawing.StringAlignment]::Center
        $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $tb = New-Brush (New-Color 255 255 255)
        $g.DrawString($tag, $fTag, $tb, $band, $sf)
        $tb.Dispose(); $sf.Dispose()
    }

    function New-ExplorerBase([int]$selectedIndex) {
        $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic

        $bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 0, $W, $H)), $cDesktop1, $cDesktop2, 35.0)
        $g.FillRectangle($bg, 0, 0, $W, $H)
        $bg.Dispose()
        $glowBrush = New-Brush ([System.Drawing.Color]::FromArgb(28, 120, 190, 255))
        $g.FillEllipse($glowBrush, 760, -320, 1180, 760)
        $glowBrush.Dispose()

        $shadowPath = New-RoundPath ($WinX + 5) ($WinY + 7) $WinW $WinH 13
        $shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(105, 0, 0, 0))
        $g.FillPath($shadowBrush, $shadowPath)
        $shadowBrush.Dispose(); $shadowPath.Dispose()

        $winPath = New-RoundPath $WinX $WinY $WinW $WinH 12
        $winBrush = New-Brush $cWin
        $winPen = New-Pen $cWinBorder 1
        $g.FillPath($winBrush, $winPath)
        $g.DrawPath($winPen, $winPath)
        $winBrush.Dispose(); $winPen.Dispose(); $winPath.Dispose()

        $titlePath = New-RoundPath $WinX $WinY $WinW 44 12
        $titleBrush = New-Brush $cTitle
        $g.FillPath($titleBrush, $titlePath)
        $g.FillRectangle($titleBrush, $WinX, $WinY + 30, $WinW, 14)
        $titleBrush.Dispose(); $titlePath.Dispose()

        $tabPath = New-RoundPath ($WinX + 8) ($WinY + 6) 252 36 7
        $tabBrush = New-Brush $cTab
        $tabPen = New-Pen (New-Color 197 207 221) 1
        $g.FillPath($tabBrush, $tabPath)
        $g.DrawPath($tabPen, $tabPath)
        $tabBrush.Dispose(); $tabPen.Dispose(); $tabPath.Dispose()
        Draw-MiniFolder $g ($WinX + 20) ($WinY + 18)
        $tb = New-Brush $cText
        $g.DrawString($titleFolderText, $fTab, $tb, ($WinX + 54), ($WinY + 13))
        $tb.Dispose()
        Draw-VectorGlyph $g 'close' ($WinX + 228) ($WinY + 16) 14 $cMuted
        Draw-VectorGlyph $g 'plus' ($WinX + 274) ($WinY + 14) 16 $cText

        Draw-VectorGlyph $g 'minimize' ($WinX + $WinW - 142) ($WinY + 14) 16 $cText
        Draw-VectorGlyph $g 'maximize' ($WinX + $WinW - 94) ($WinY + 14) 16 $cText
        Draw-VectorGlyph $g 'close' ($WinX + $WinW - 46) ($WinY + 14) 16 $cText

        $navBg = New-Brush (New-Color 245 248 252)
        $g.FillRectangle($navBg, $WinX + 1, $WinY + 44, $WinW - 2, 48)
        $navBg.Dispose()
        Draw-VectorGlyph $g 'back' ($WinX + 24) ($WinY + 60) 16 $cText
        Draw-VectorGlyph $g 'forward' ($WinX + 62) ($WinY + 60) 16 (New-Color 168 178 192)
        Draw-VectorGlyph $g 'up' ($WinX + 100) ($WinY + 60) 16 (New-Color 168 178 192)
        Draw-VectorGlyph $g 'refresh' ($WinX + 138) ($WinY + 60) 16 $cText

        $addrX = $WinX + 170; $addrY = $WinY + 52; $addrH = 32
        $searchX = $WinX + $WinW - 474; $searchY = $addrY; $searchW = 454; $searchH = 32
        $addrW = $searchX - 18 - $addrX
        $ap = New-RoundPath $addrX $addrY $addrW $addrH 5
        $ab = New-Brush $cCard
        $apen = New-Pen (New-Color 207 216 228) 1
        $g.FillPath($ab, $ap); $g.DrawPath($apen, $ap)
        $ab.Dispose(); $apen.Dispose(); $ap.Dispose()
        Draw-VectorGlyph $g 'pc' ($addrX + 14) ($addrY + 8) 15 $cMuted
        $bTex = New-Brush $cText
        $bMut = New-Brush $cMuted
        $cx = $addrX + 38
        $g.DrawString($addrPC, $fBread, $bTex, $cx, ($addrY + 8))
        $cx += [int]$g.MeasureString($addrPC, $fBread).Width + 8
        Draw-VectorGlyph $g 'chevron-right' $cx ($addrY + 8) 14 $cMuted
        $cx += 16
        $g.DrawString($addrDocs, $fBread, $bTex, $cx, ($addrY + 8))
        $cx += [int]$g.MeasureString($addrDocs, $fBread).Width + 8
        Draw-VectorGlyph $g 'chevron-right' $cx ($addrY + 8) 14 $cMuted
        $cx += 16
        $g.DrawString($titleFolderText, $fBreadBold, $bMut, $cx, ($addrY + 8))
        $bTex.Dispose(); $bMut.Dispose()

        $sp = New-RoundPath $searchX $searchY $searchW $searchH 5
        $sb = New-Brush $cCard
        $spen = New-Pen (New-Color 207 216 228) 1
        $g.FillPath($sb, $sp); $g.DrawPath($spen, $sp)
        $sb.Dispose(); $spen.Dispose(); $sp.Dispose()
        Draw-VectorGlyph $g 'search' ($searchX + 12) ($searchY + 8) 15 $cMuted
        $searchBrush = New-Brush $cMuted
        $g.DrawString($searchText, $fMeta, $searchBrush, ($searchX + 36), ($searchY + 7))
        $searchBrush.Dispose()

        $cmdBg = New-Brush (New-Color 251 252 254)
        $g.FillRectangle($cmdBg, $WinX + 1, $WinY + 92, $WinW - 2, 44)
        $cmdBg.Dispose()
        $sepPen = New-Pen $cLine 1
        $g.DrawLine($sepPen, $WinX + 1, $WinY + 136, $WinX + $WinW - 1, $WinY + 136)
        $sepPen.Dispose()

        $cmdY = $WinY + 104
        $newBtn = New-RoundPath ($WinX + 18) $cmdY 54 28 5
        $newBtnBrush = New-Brush (New-Color 226 239 251)
        $g.FillPath($newBtnBrush, $newBtn)
        $newBtnBrush.Dispose(); $newBtn.Dispose()
        $plusPen = New-Pen $cAccent 1.6
        $g.DrawEllipse($plusPen, ($WinX + 25), ($cmdY + 5), 18, 18)
        $g.DrawLine($plusPen, ($WinX + 34), ($cmdY + 9), ($WinX + 34), ($cmdY + 19))
        $g.DrawLine($plusPen, ($WinX + 29), ($cmdY + 14), ($WinX + 39), ($cmdY + 14))
        $plusPen.Dispose()
        $cmdBrush = New-Brush $cAccent
        $g.DrawString($newText, $fCmd, $cmdBrush, ($WinX + 48), ($cmdY + 5))
        $cmdBrush.Dispose()
        Draw-VectorGlyph $g 'chevron-down' ($WinX + 82) ($cmdY + 8) 12 $cAccent
        $vsep = New-Pen $cLine 1
        $g.DrawLine($vsep, ($WinX + 104), ($cmdY + 4), ($WinX + 104), ($cmdY + 26))
        $vsep.Dispose()

        $cmdBrush = New-Brush $cText
        $cmdItems = @(
            @{ X = 118; Icon = 'cut'; Text = $cutText },
            @{ X = 190; Icon = 'copy'; Text = $copyText },
            @{ X = 262; Icon = 'paste'; Text = $pasteText },
            @{ X = 334; Icon = 'rename'; Text = $renameText },
            @{ X = 406; Icon = 'share'; Text = $shareText },
            @{ X = 478; Icon = 'delete'; Text = $deleteText }
        )
        foreach ($item in $cmdItems) {
            Draw-VectorGlyph $g $item.Icon ($WinX + $item.X) ($cmdY + 7) 15 $cText
            $g.DrawString($item.Text, $fCmd, $cmdBrush, ($WinX + $item.X + 20), ($cmdY + 5))
        }
        $g.DrawString($sortText, $fCmd, $cmdBrush, ($WinX + $WinW - 244), ($cmdY + 5))
        Draw-VectorGlyph $g 'sort' ($WinX + $WinW - 266) ($cmdY + 7) 15 $cText
        $g.DrawString($viewText, $fCmd, $cmdBrush, ($WinX + $WinW - 166), ($cmdY + 5))
        Draw-VectorGlyph $g 'view' ($WinX + $WinW - 188) ($cmdY + 7) 15 $cText
        Draw-VectorGlyph $g 'more' ($WinX + $WinW - 78) ($cmdY + 7) 15 $cText
        $cmdBrush.Dispose()

        $navPane = New-Brush $cNavBg
        $g.FillRectangle($navPane, $WinX + 1, $WinY + 137, 216, ($WinH - 174))
        $navPane.Dispose()
        $navBorder = New-Pen $cLine 1
        $g.DrawLine($navBorder, ($WinX + 217), ($WinY + 137), ($WinX + 217), ($WinY + $WinH - 37))
        $navBorder.Dispose()

        $navItems = @(
            @{ Y = 156; Icon = 'home'; Text = (Get-LocalText '主页' 'Home'); Indent = 0; Bold = $false },
            @{ Y = 190; Icon = 'gallery'; Text = (Get-LocalText '图库' 'Gallery'); Indent = 0; Bold = $false },
            @{ Y = 224; Icon = 'cloud'; Text = 'OneDrive'; Indent = 0; Bold = $false },
            @{ Y = 274; Icon = 'pc'; Text = (Get-LocalText '此电脑' 'This PC'); Indent = 0; Bold = $true },
            @{ Y = 308; Icon = 'desktop'; Text = (Get-LocalText '桌面' 'Desktop'); Indent = 18; Bold = $false },
            @{ Y = 342; Icon = 'download'; Text = (Get-LocalText '下载' 'Downloads'); Indent = 18; Bold = $false },
            @{ Y = 376; Icon = 'doc'; Text = (Get-LocalText '文档' 'Documents'); Indent = 18; Bold = $false },
            @{ Y = 442; Icon = 'image'; Text = (Get-LocalText '图片' 'Pictures'); Indent = 18; Bold = $false },
            @{ Y = 476; Icon = 'music'; Text = (Get-LocalText '音乐' 'Music'); Indent = 18; Bold = $false },
            @{ Y = 510; Icon = 'video'; Text = (Get-LocalText '视频' 'Videos'); Indent = 18; Bold = $false },
            @{ Y = 544; Icon = 'drive'; Text = (Get-LocalText '本地磁盘 (C:)' 'Local Disk (C:)'); Indent = 18; Bold = $false },
            @{ Y = 578; Icon = 'network'; Text = (Get-LocalText '网络' 'Network'); Indent = 18; Bold = $false }
        )
        $navBrush = New-Brush $cText
        foreach ($ni in $navItems) {
            $ix = $WinX + 22 + $ni.Indent
            Draw-VectorGlyph $g $ni.Icon $ix ($WinY + $ni.Y) 16 $cText
            $font = if ($ni.Bold) { $fNavBold } else { $fNav }
            $g.DrawString($ni.Text, $font, $navBrush, ($ix + 25), ($WinY + $ni.Y - 1))
        }
        $samplesY = $WinY + 410
        $samplesSel = New-RoundPath ($WinX + 48) $samplesY 160 28 4
        $samplesSelBrush = New-Brush $cSelect
        $g.FillPath($samplesSelBrush, $samplesSel)
        $samplesSelBrush.Dispose(); $samplesSel.Dispose()
        Draw-MiniFolder $g ($WinX + 62) ($samplesY + 7)
        $g.DrawString('Samples', $fNavBold, $navBrush, ($WinX + 86), ($samplesY + 4))
        $navBrush.Dispose()

        Draw-VectorGlyph $g 'chevron-down' ($WinX + 20) ($WinY + 378) 12 $cMuted
        Draw-VectorGlyph $g 'chevron-down' ($WinX + 194) ($WinY + 548) 12 $cMuted

        $mainX = $WinX + 218
        $headerBrush = New-Brush (New-Color 246 248 251)
        $g.FillRectangle($headerBrush, $mainX, $WinY + 138, ($WinW - 220), 36)
        $headerBrush.Dispose()
        $hdrPen = New-Pen $cLine 1
        $g.DrawLine($hdrPen, $mainX, ($WinY + 174), ($WinX + $WinW - 1), ($WinY + 174))
        $hdrPen.Dispose()
        $mutedBrush = New-Brush $cMuted
        $g.DrawString($colName, $fHeader, $mutedBrush, ($WinX + 244), ($WinY + 150))
        $g.DrawString($colDate, $fHeader, $mutedBrush, $ColDateX, ($WinY + 150))
        $g.DrawString($colType, $fHeader, $mutedBrush, $ColTypeX, ($WinY + 150))
        $sizeSf = New-Object System.Drawing.StringFormat
        $sizeSf.Alignment = [System.Drawing.StringAlignment]::Far
        $g.DrawString($colSize, $fHeader, $mutedBrush, $ColSizeRight, ($WinY + 150), $sizeSf)
        $sizeSf.Dispose()

        $nameBrush = New-Brush $cText
        $metaBrush = New-Brush $cMuted
        $selectedSize = ''
        for ($i = 0; $i -lt $Files.Count; $i++) {
            $file = $Files[$i]
            $ry = $RowY0 + $i * $RowStep
            $selected = ($i -eq $selectedIndex)
            if ($selected) {
                $rp = New-RoundPath ($RowX + 2) $ry ($RowW - 4) $RowH 5
                $rb = New-Brush $cSelect
                $rpen = New-Pen $cSelectBorder 1
                $g.FillPath($rb, $rp)
                $g.DrawPath($rpen, $rp)
                $rb.Dispose(); $rpen.Dispose(); $rp.Dispose()
                $selectedSize = Get-FileSizeLabel $file
            }
            Draw-FileIcon $g $file ($RowX + 12) ($ry + 4)
            $g.DrawString([string]$file.Name, $fName, $nameBrush, ($RowX + 50), ($ry + 9))
            $g.DrawString((Get-FileDateLabel $i), $fMeta, $metaBrush, $ColDateX, ($ry + 10))
            $g.DrawString((Get-FileTypeLabel $file), $fMeta, $metaBrush, $ColTypeX, ($ry + 10))
            $sizeSf2 = New-Object System.Drawing.StringFormat
            $sizeSf2.Alignment = [System.Drawing.StringAlignment]::Far
            $g.DrawString((Get-FileSizeLabel $file), $fMeta, $metaBrush, $ColSizeRight, ($ry + 10), $sizeSf2)
            $sizeSf2.Dispose()
        }
        $nameBrush.Dispose(); $metaBrush.Dispose()

        $statusY = $WinY + $WinH - 36
        $statusBg = New-Brush (New-Color 247 249 252)
        $g.FillRectangle($statusBg, $WinX + 1, $statusY, $WinW - 2, 35)
        $statusBg.Dispose()
        $statusPen = New-Pen $cLine 1
        $g.DrawLine($statusPen, $WinX + 1, $statusY, $WinX + $WinW - 1, $statusY)
        $statusPen.Dispose()
        $statusBrush = New-Brush $cMuted
        $statusText = $countText
        if ($selectedSize) { $statusText = $countText + '   |   ' + (Get-LocalText ("1 个项目$selectedWord  $selectedSize") ("1 item $selectedWord  $selectedSize")) }
        $g.DrawString($statusText, $fSmall, $statusBrush, ($WinX + 236), ($statusY + 9))
        $wmSf = New-Object System.Drawing.StringFormat
        $wmSf.Alignment = [System.Drawing.StringAlignment]::Far
        $g.DrawString($watermarkText, $fSmall, $statusBrush, ($WinX + $WinW - 20), ($statusY + 9), $wmSf)
        $wmSf.Dispose()
        $statusBrush.Dispose()

        $g.Dispose()
        return $bmp
    }

    $bases = @()
    for ($i = 0; $i -lt $Files.Count; $i++) { $bases += (New-ExplorerBase $i) }

    $jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
    $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]88)

    $script:outIndex = 0
    $script:frameCount = 0
    function Get-RowCenter([int]$idx) {
        return @(($RowX + 132), ($RowY0 + $idx * $RowStep + $RowH * 0.5))
    }
    function Get-Ease([double]$t) {
        if ($t -le 0) { return 0.0 }
        if ($t -ge 1) { return 1.0 }
        return $t * $t * (3 - 2 * $t)
    }
    function Get-EaseInOut([double]$t) {
        if ($t -le 0) { return 0.0 }
        if ($t -ge 1) { return 1.0 }
        if ($t -lt 0.5) { return 4.0 * $t * $t * $t }
        $q = -2.0 * $t + 2.0
        return 1.0 - ($q * $q * $q) / 2.0
    }
    function Get-HumanPoint([double]$sx, [double]$sy, [double]$tx, [double]$ty, [double]$u, [double]$bend) {
        $u = [Math]::Max(0.0, [Math]::Min(1.0, $u))
        $e = Get-EaseInOut $u
        $dx = $tx - $sx; $dy = $ty - $sy
        $dist = [Math]::Sqrt($dx * $dx + $dy * $dy)
        if ($dist -lt 0.001) { return @($tx, $ty) }
        $nx = -$dy / $dist; $ny = $dx / $dist
        $c1x = $sx + $dx * 0.30 + $nx * $bend
        $c1y = $sy + $dy * 0.30 + $ny * $bend
        $c2x = $sx + $dx * 0.68 + $nx * $bend * 0.55
        $c2y = $sy + $dy * 0.68 + $ny * $bend * 0.55
        $mt = 1.0 - $e
        $bx = $mt * $mt * $mt * $sx + 3.0 * $mt * $mt * $e * $c1x + 3.0 * $mt * $e * $e * $c2x + $e * $e * $e * $tx
        $by = $mt * $mt * $mt * $sy + 3.0 * $mt * $mt * $e * $c1y + 3.0 * $mt * $e * $e * $c2y + $e * $e * $e * $ty
        $trem = [Math]::Sin($e * [Math]::PI * 3.1) * 0.9 * [Math]::Sin($e * [Math]::PI)
        return @(($bx + $nx * $trem), ($by + $ny * $trem))
    }

    function Emit-Frame {
        param(
            [int]$Selected,
            [int]$PreviewIndex,
            [double]$CursorX = -1,
            [double]$CursorY = -1,
            [bool]$ShowCursor = $false,
            [bool]$KeyPressed = $false,
            [double]$RippleAge = -1,
            [double]$RippleX = 0,
            [double]$RippleY = 0
        )
        $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.DrawImageUnscaled($bases[$Selected], 0, 0)

        if ($PreviewIndex -ge 0) {
            $framePath = Join-Path $FramesDir ("frame_{0:D5}.jpg" -f $PreviewIndex)
            if (-not (Test-Path -LiteralPath $framePath)) { throw "Missing captured frame: $framePath" }
            $shPath = New-RoundPath ($PrevX - 8) ($PrevY - 2) ($PrevW + 16) ($PrevH + 14) 16
            $shBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(90, 0, 0, 0))
            $g.FillPath($shBrush, $shPath)
            $shBrush.Dispose(); $shPath.Dispose()
            $shPath2 = New-RoundPath ($PrevX - 3) $PrevY ($PrevW + 6) ($PrevH + 5) 12
            $shBrush2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(80, 0, 0, 0))
            $g.FillPath($shBrush2, $shPath2)
            $shBrush2.Dispose(); $shPath2.Dispose()

            $bytes = [System.IO.File]::ReadAllBytes($framePath)
            $ms = New-Object System.IO.MemoryStream(, $bytes)
            $img = [System.Drawing.Image]::FromStream($ms)
            $g.DrawImage($img, $PrevX, $PrevY, $PrevW, $PrevH)
            $img.Dispose(); $ms.Dispose()
            $borderPen = New-Pen (New-Color 70 79 94) 1.2
            $g.DrawRectangle($borderPen, $PrevX, $PrevY, $PrevW - 1, $PrevH - 1)
            $borderPen.Dispose()
        }

        # Space hint chip at the bottom-left of the file list.
        $hintW = 258; $hintH = 34
        $hintX = [int](($W - $hintW) / 2); $hintY = $H - 92
        $chipShadow = New-RoundPath ($hintX + 1) ($hintY + 2) $hintW $hintH 17
        $chipShadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(42, 0, 0, 0))
        $g.FillPath($chipShadowBrush, $chipShadow)
        $chipShadowBrush.Dispose(); $chipShadow.Dispose()
        $chip = New-RoundPath $hintX $hintY $hintW $hintH 17
        $chipBrush = New-Brush (New-Color 255 255 255)
        $chipPen = New-Pen (New-Color 205 214 226) 1
        $g.FillPath($chipBrush, $chip); $g.DrawPath($chipPen, $chip)
        $chipBrush.Dispose(); $chipPen.Dispose(); $chip.Dispose()
        $keyX = $hintX + 10; $keyY = $hintY + 6; $keyW = 60; $keyH = 22
        if ($KeyPressed) { $keyY += 1 }
        $kp = New-RoundPath $keyX $keyY $keyW $keyH 5
        $kb = New-Brush $(if ($KeyPressed) { $cAccent } else { New-Color 239 243 248 })
        $kpen = New-Pen $(if ($KeyPressed) { New-Color 100 175 235 } else { New-Color 176 188 203 }) 1
        $g.FillPath($kb, $kp); $g.DrawPath($kpen, $kp)
        $kb.Dispose(); $kpen.Dispose(); $kp.Dispose()
        $ksf = New-Object System.Drawing.StringFormat
        $ksf.Alignment = [System.Drawing.StringAlignment]::Center
        $ksf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $krect = New-Object System.Drawing.RectangleF($keyX, $keyY, $keyW, $keyH)
        $ktext = New-Brush $(if ($KeyPressed) { New-Color 255 255 255 } else { New-Color 45 55 68 })
        $g.DrawString('Space', $fKey, $ktext, $krect, $ksf)
        $ktext.Dispose(); $ksf.Dispose()
        $hintBrush = New-Brush $cText
        $hintLabel = if ($PreviewIndex -ge 0) { $hintClose } else { $hintOpen }
        $g.DrawString($hintLabel, $fCmd, $hintBrush, ($keyX + $keyW + 12), ($hintY + 8))
        $hintBrush.Dispose()

        if ($ShowCursor -and $CursorX -ge 0 -and $CursorY -ge 0) {
            $pts = [System.Drawing.PointF[]]@(
                (New-Object System.Drawing.PointF([single]$CursorX, [single]$CursorY)),
                (New-Object System.Drawing.PointF([single]$CursorX, [single]($CursorY + 18))),
                (New-Object System.Drawing.PointF([single]($CursorX + 4.6), [single]($CursorY + 13.8))),
                (New-Object System.Drawing.PointF([single]($CursorX + 8.0), [single]($CursorY + 21.5))),
                (New-Object System.Drawing.PointF([single]($CursorX + 11.0), [single]($CursorY + 20.0))),
                (New-Object System.Drawing.PointF([single]($CursorX + 8.0), [single]($CursorY + 12.8))),
                (New-Object System.Drawing.PointF([single]($CursorX + 14.0), [single]($CursorY + 12.8)))
            )
            $curBrush = New-Brush (New-Color 255 255 255)
            $curPen = New-Pen (New-Color 0 0 0) 1.4
            $curPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
            $g.FillPolygon($curBrush, $pts)
            $g.DrawPolygon($curPen, $pts)
            $curBrush.Dispose(); $curPen.Dispose()
        }

        if ($RippleAge -ge 0 -and $RippleAge -lt 0.45) {
            $t = $RippleAge / 0.45
            $rad = [single](6 + $t * 28)
            $alpha = [int]((1 - $t) * 220)
            $ripPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($alpha, 0, 120, 212), 2.2)
            $g.DrawEllipse($ripPen, [single]($RippleX - $rad), [single]($RippleY - $rad), [single]($rad * 2), [single]($rad * 2))
            $ripPen.Dispose()
        }

        $outPath = Join-Path $OutDir ("frame_{0:D5}.jpg" -f $script:outIndex)
        $bmp.Save($outPath, $jpegCodec, $encParams)
        $g.Dispose(); $bmp.Dispose()
        $script:outIndex++
    }

    # Pre-roll: move to the first file, click to select, press Space, preview opens.
    $preN = [Math]::Max(1, [int][Math]::Round(1.8 * $Fps))
    $firstSel = [int]$Clips[0].SelectedIndex
    $firstRow = Get-RowCenter $firstSel
    for ($i = 0; $i -lt $preN; $i++) {
        $t = $i / $Fps
        $p = Get-HumanPoint 480.0 520.0 $firstRow[0] $firstRow[1] (($t - 0.08) / 0.72) 44.0
        $cx = $p[0]; $cy = $p[1]
        if ($t -ge 0.80) {
            $settle = [Math]::Min(1.0, ($t - 0.80) / 0.35)
            $cx += 1.5 * $settle; $cy += 1.0 * $settle
        }
        Emit-Frame -Selected $firstSel -PreviewIndex -1 -CursorX $cx -CursorY $cy -ShowCursor $true -KeyPressed ($t -ge 1.05 -and $t -lt 1.42) -RippleAge ($t - 0.80) -RippleX $firstRow[0] -RippleY $firstRow[1]
    }

    for ($ci = 0; $ci -lt $Clips.Count; $ci++) {
        $clip = $Clips[$ci]
        $sel = [int]$clip.SelectedIndex
        if ($ci -gt 0) {
            $prev = $Clips[$ci - 1]
            $prevSel = [int]$prev.SelectedIndex
            $prevRow = Get-RowCenter $prevSel
            $newRow = Get-RowCenter $sel
            $holdIndex = [int]$prev.StartIndex + [int]$prev.FrameCount - 1
            $transN = [Math]::Max(1, [int][Math]::Round(0.85 * $Fps))
            $bend = if (($newRow[1] - $prevRow[1]) -ge 0) { 14.0 } else { -12.0 }
            for ($i = 0; $i -lt $transN; $i++) {
                $t = $i / $Fps
                $p = Get-HumanPoint $prevRow[0] $prevRow[1] $newRow[0] $newRow[1] ($t / 0.46) $bend
                $cx = $p[0]; $cy = $p[1]
                if ($t -ge 0.49) {
                    $settle = [Math]::Min(1.0, ($t - 0.49) / 0.30)
                    $cx += 2.0 * $settle; $cy += 1.0 * $settle
                }
                $currentSel = if ($t -ge 0.49) { $sel } else { $prevSel }
                Emit-Frame -Selected $currentSel -PreviewIndex $holdIndex -CursorX $cx -CursorY $cy -ShowCursor $true -KeyPressed $false -RippleAge ($t - 0.49) -RippleX $newRow[0] -RippleY $newRow[1]
            }
        }
        for ($j = 0; $j -lt [int]$clip.FrameCount; $j++) {
            $gidx = [int]$clip.StartIndex + $j
            Emit-Frame -Selected $sel -PreviewIndex $gidx -ShowCursor $false
        }
    }

    # Closing: press Space again and hide the preview window.
    $lastClip = $Clips[$Clips.Count - 1]
    $lastSel = [int]$lastClip.SelectedIndex
    $lastIndex = [int]$lastClip.StartIndex + [int]$lastClip.FrameCount - 1
    $closeN = [Math]::Max(1, [int][Math]::Round(1.1 * $Fps))
    for ($i = 0; $i -lt $closeN; $i++) {
        $t = $i / $Fps
        $hasPreview = $t -lt 0.35
        Emit-Frame -Selected $lastSel -PreviewIndex $(if ($hasPreview) { $lastIndex } else { -1 }) -ShowCursor $false -KeyPressed ($t -ge 0.05 -and $t -lt 0.45)
    }

    foreach ($b in $bases) { $b.Dispose() }
    $encParams.Dispose()
    $script:frameCount = $script:outIndex
    Write-Host ("Composed {0} frames with mock file manager" -f $script:frameCount)
    return $script:frameCount
}