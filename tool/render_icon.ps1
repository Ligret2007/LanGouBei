# Run on Windows. All geometry is in a 100 x 100 design space.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$project = Split-Path $PSScriptRoot
function New-Ink([string]$hex) { [Drawing.ColorTranslator]::FromHtml($hex) }
function Write-PupIcon([string]$path, [int]$size, [single]$scale) {
  $bitmap = [Drawing.Bitmap]::new($size,$size,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $canvas = [Drawing.Graphics]::FromImage($bitmap)
  $canvas.SmoothingMode = 'AntiAlias'
  $canvas.PixelOffsetMode = 'HighQuality'
  $canvas.ScaleTransform($size/100.0,$size/100.0)
  $field = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.PointF]::new(20,-10),[Drawing.PointF]::new(81,110),(New-Ink '#c5d2f1'),(New-Ink '#7983b6'))
  $canvas.FillRectangle($field,-1,-1,102,102)
  $field.Dispose()
  $canvas.TranslateTransform(50,50)
  $canvas.ScaleTransform($scale,$scale)
  $canvas.TranslateTransform(-50,-50)
  function Write-Leaf([single[]]$p,[string]$top,[string]$bottom) {
    $shape = [Drawing.Drawing2D.GraphicsPath]::new()
    for ($i=0; $i -lt $p.Length-2; $i+=6) {
      $shape.AddBezier($p[$i],$p[$i+1],$p[$i+2],$p[$i+3],$p[$i+4],$p[$i+5],$p[$i+6],$p[$i+7])
    }
    $shape.CloseFigure()
    $brush = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.PointF]::new(44,16),[Drawing.PointF]::new(54,85),(New-Ink $top),(New-Ink $bottom))
    $canvas.FillPath($brush,$shape)
    $brush.Dispose()
    $shape.Dispose()
  }
  function Write-Stroke([single[]]$p,[single]$weight,[string]$color) {
    $pen=[Drawing.Pen]::new((New-Ink $color),$weight)
    $pen.StartCap=$pen.EndCap=$pen.LineJoin='Round'
    $pathLine=[Drawing.Drawing2D.GraphicsPath]::new()
    for ($j=0; $j -lt $p.Length-2; $j+=6) {
      $pathLine.AddBezier($p[$j],$p[$j+1],$p[$j+2],$p[$j+3],$p[$j+4],$p[$j+5],$p[$j+6],$p[$j+7])
    }
    $canvas.DrawPath($pen,$pathLine)
    $pathLine.Dispose()
    $pen.Dispose()
  }
  $ink='#303350'
  $cream='#fffdfa'
  $ear='#44486b'
  $lilac='#b9c5f6'
  # A flashcard, with the two letters drawn as strokes.
  Write-Leaf @(21,50,21,46,24,44,28,44,72,44,79,44,79,50,79,58,79,70,79,79,79,84,76,86,72,86,58,86,42,86,28,86,24,86,21,84,21,79) '#edf0ff' $lilac
  Write-Stroke @(36,78,38,73,40,68,42,64,42.4,63,43.6,63,44,64,46,68,48,73,50,78) 3.5 $ink
  Write-Stroke @(38.5,73.5,40,73.5,46,73.5,47.5,73.5) 3 $ink
  Write-Stroke @(63.5,73,63.5,66,53.5,66,53.5,73,53.5,80,63.5,80,63.5,73,63.5,71,63.5,70,63.5,68,63.5,71,63.5,74,63.5,78) 3.3 $ink
  # Sleeping pup. Ear shapes are mirrored around the bridge of the nose.
  Write-Leaf @(23,45,23,28,34,16,50,16,66,16,77,28,77,45,77,57,64,59,50,59,36,59,23,57,23,45) $cream '#f3e9e2'
  foreach ($side in 1,-1) {
    $save=$canvas.Save()
    if ($side -lt 0) {
      $canvas.TranslateTransform(100,0)
      $canvas.ScaleTransform(-1,1)
    }
    Write-Leaf @(37,19,32,16,24,20,17,31,10,42,9,52,15,54,20,56,26,52,28,43,30,33,31,26,37,19) $ear $ink
    Write-Stroke @(34,39,36,42,40,42,42,39) 3.2 $ink
    Write-Leaf @(21,56,21,51,24,48,29,48,35,48,38,53,37,58,36,63,21,63,21,56) $cream '#f6f3f2'
    $canvas.Restore($save)
  }
  Write-Leaf @(44.5,46,44.5,42,55.5,42,55.5,46,55.5,48,52,51,50,51,48,51,44.5,48,44.5,46) $ink $ink
  Write-Stroke @(50,49,50,52,48,53,46,52,48,53,50,52,50,49,50,52,52,53,54,52) 1.7 $ink
  Write-Stroke @(74,14,76,14,79,14,82,14,80,17,76,20,74,23,77,23,80,23,82,23) 2.8 '#fafaff'
  $canvas.Dispose()
  $bitmap.Save($path,[Drawing.Imaging.ImageFormat]::Png)
  $bitmap.Dispose()
}
$files = Get-ChildItem -Path "$project/android/app/src/main/res/mipmap-*/ic_launcher*.png","$project/ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png"
foreach ($file in $files) {
  $old = [Drawing.Image]::FromFile($file.FullName)
  $size = $old.Width
  $old.Dispose()
  $scale = if ($file.Name -like '*foreground*') { .72 } else { .94 }
  Write-PupIcon $file.FullName $size $scale
}
Write-PupIcon "$project/assets/book.png" 512 .94
