<#
    Turns an mp4 into a ready to go Jim's Movie Theater add-on mod.

      1. ffmpeg makes a 1280x720 (or -Width x -Height) 30fps silent video, black bars if the shape doesn't fit
      2. RAD Video Tools compresses that to a bk2 with no audio in it
      3. ffmpeg rips the audio out to oggs, 10 second audio chunks
      4. Make-MovieColors.ps1 makes the screen glow colors, 30 a second to match the bink, one txt per video chunk
      5. it all gets laid out as a workshop item with the mod in it, the registration, sound script and translation

    The easy way is to put movie.mp4 and movie-trailer.mp4 in a folder and drag the movie.mp4 onto Make-JimsMovie.bat.
    It asks a few questions and makes the mod in that folder, the trailer is optional. Forgot the trailer? Drag
    movie-trailer.mp4 on its own and it offers to add just the trailer to the movie add-on in that folder.
    A movie-poster.png (or jpg) next to the movie becomes the poster in the tape and film can tooltip. Drag a poster
    on its own and it goes into a movie add-on that's already in that folder. Or:

    .\Make-JimsMovie.ps1 -Video "D:\movies\nosferatu.mp4" -Name "Nosferatu"

    -Id          code name used for file names and ids, letters and numbers. defaults to the name squished
    -Trailer     makes this video the trailer for a movie add-on you already made, pass that movie's -Id
    -Genre       sets the moodle rewards: action, comedy, drama, horror, scifi. leave it off for the default mix
    -Mono        mono audio instead of stereo
    -SampleRate  audio sample rate, 22050 say. leave it off to keep the source's
    -SmallAudio  mono at 22050, about a quarter of the memory. the game decodes the whole ogg into memory
                 when it plays, so a 2 hour stereo movie is ~2.6 GB of RAM and a long freeze at Start Movie
    -AudioTrack  which audio track to use when the movie has more than one, 1 is the first. ffmpeg picks if it's left off
    -ExtraAudioTrack  another audio track players can switch to in the movie window, another language say.
                 Make-JimsAudio.ps1 does the work once the movie's done
    -ExtraAudioLanguage  game language code for that track, EN, ES, JP and so on. defaults to the track's language
    -AllAudio    every other audio track with a language becomes one players can switch to, instead of -ExtraAudioTrack
    -AudioTracks  the audio tracks players can switch to, "2,3,5". same language ones each get their own entry
    -AudioGain   makes the audio louder in dB, 18 say, negative turns it down. for quiet sources, 0 by default
    -TrailerAudioGain  the same thing for the trailer -Ask picks up
    -Normalize   evens out the loudness in two passes so every movie comes out about as loud, a few extra minutes.
                 the audio gains get left out when it's on. JimsLoudness.ps1 has to be next to this script
    -TrailerFile  a trailer video to make along with the movie, without -Ask finding it
    -Poster      a picture for the tape and film can tooltip, png, jpg, webp or bmp. -Ask finds <movie>-poster or
                 movie-poster next to the movie. pass a picture as -Video with -Id to add it to a movie already made
    -BurnSubtitles  subtitles to burn right into the picture, an .srt or the like, or a video with subtitle tracks.
                 it can be the movie itself. any language works, but they can't be turned off in game
    -BurnTrack   which subtitle track to burn in, when there's more than one. 1 is the first
    -BurnFont    font for burned in subtitles, "Yu Gothic" or "Microsoft YaHei" say. .ass files keep their own unless you pass this
    -Captions    subtitles to make caption tracks from, same kinds of files as -BurnSubtitles. players pick them from the
                 movie window and they can be turned off. Make-JimsCaptions.ps1 does the work once the movie's done
    -CaptionTrack     which subtitle track to make captions from, when there's more than one. 1 is the first
    -CaptionLanguage  game language code for those captions, EN, ES, RU and so on. defaults to the track's language or EN
    -AllCaptions  caption tracks for every language in the -Captions file instead of one -CaptionTrack
    -CaptionPicks  caption tracks from one file or more, track*file joined by |, like "1*D:\a.mkv|2*D:\a.mkv|1*D:\a.srt".
                 the window passes this
    -AudioChunkSeconds  how long each audio chunk is, 10 by default. 0 makes one ogg for the whole movie
    -AudioChunkOverlap  seconds each audio chunk runs past its end so the mod can crossfade to the next, 0.3 by default
    -VideoChunkSeconds  cuts the bink into chunks this long so late comers can join at the next one, 60 by default.
                 0 makes one bink for the whole movie
    -BinkJobs    how many video chunks RAD compresses at once, 1 by default. more uses more CPU and memory
                 and finishes sooner. only helps when the movie's cut into video chunks
    -Quality     how sharp the picture is: Basic, Good, Better or Best. Good by default. sets the three below
                   Basic   0.40, smooth and contrast
                   Good    0.50, smooth and contrast
                   Better  0.50, contrast
                   Best    0.60, no smooth or contrast
    -BinkQuality  RAD's quality, 0.001 (small, rough) to 1 (big, sharp), overrides -Quality's. 0.4 is about the size
                 RAD's automatic rate makes at 360p-480p. 0 goes back to the automatic rate, which is about twice as slow
                 and sizes the bink by the video it's fed, so it comes out several times bigger now
    -Smooth      RAD smooths the picture 1%, helps file size and encode speed
    -Contrast    RAD bumps the contrast a little so the almost-blacks go darker, helps file size and encode speed
                 from a PowerShell prompt -Smooth:$false or -Contrast:$false turns one off, the .bat can't pass those,
                 pick the -Quality step without it instead
    -Width      bink width, 1280 by default. has to be a multiple of 16 or the picture skews in game
    -Height      bink height, 720 by default. even numbers only
    -OutDir      where the workshop item goes, defaults to the Workshop folder in Zomboid in your user folder.
                 -ModsDir still works. add-ons made before the workshop layout get updated where they are
    -LocalMod    makes just the mod folder to play yourself, no workshop item. -OutDir defaults to Zomboid\mods with it
    -Description  what the workshop page says about the movie, steam bbcode works. -DescriptionFile reads it from a
                 txt instead, for more than one line. passing either one redoes the description in a workshop.txt
                 that's already there, the rest of it stays
    -Preview     makes a minute of bink at these settings and plays it, nothing goes in the mod. it also guesses how
                 big the whole movie comes out and how long the bink takes. no sound, it's for the picture
    -PreviewStart  where the minute starts, 1:23:45, 12:30 or seconds. 10% in by default, past the opening credits
    -Ask         asks about anything that wasn't passed and makes the movie's -trailer video too if there is one.
                 the add-on goes next to the video unless -OutDir says otherwise. asks workshop item or local mod
                 unless -LocalMod was passed
#>
param(
    [string]$Video,
    [switch]$Ask,
    [switch]$PartOfMovie,
    [string]$Name,
    [string]$Id,
    [Alias("ModsDir")][string]$OutDir = (Join-Path $env:USERPROFILE "Zomboid\Workshop"),
    [switch]$Trailer,
    [switch]$LocalMod,
    [string]$Description,
    [string]$DescriptionFile,
    [string]$Genre,
    [switch]$Mono,
    [int]$SampleRate = 0,
    [switch]$SmallAudio,
    [int]$AudioTrack = 0,
    [int]$ExtraAudioTrack = 0,
    [string]$ExtraAudioLanguage,
    [switch]$AllAudio,
    [string]$AudioTracks,
    [double]$AudioGain = 0,
    [double]$TrailerAudioGain = 0,
    [switch]$Normalize,
    [string]$TrailerFile,
    [string]$Poster,
    [switch]$Preview,
    [string]$PreviewStart,
    [string]$BurnSubtitles,
    [int]$BurnTrack = 0,
    [string]$BurnFont,
    [string]$Captions,
    [int]$CaptionTrack = 0,
    [string]$CaptionLanguage,
    [switch]$AllCaptions,
    [string]$CaptionPicks,
    [double]$AudioChunkSeconds = 10,
    [double]$AudioChunkOverlap = 0.3,
    [int]$VideoChunkSeconds = 60,
    [ValidateRange(1, 64)][int]$BinkJobs = 1,
    [ValidateSet("Basic", "Good", "Better", "Best")][string]$Quality = "Good",
    [ValidateRange(0.0, 1.0)][double]$BinkQuality = 0.5,
    [switch]$Smooth,
    [switch]$Contrast,
    [int]$Width = 1280,
    [int]$Height = 720,
    [double]$ColorFps = 30,
    [int]$AudioQuality = 4,
    [string]$Rad,
    [string]$Ffmpeg = "ffmpeg",
    [string]$Ffprobe = "ffprobe"
)

$ErrorActionPreference = "Stop"
# the bink decoder pads its rows but the game reads them back unpadded, any other width comes out skewed
if ($Width % 16) { throw "-Width needs to be a multiple of 16, $Width skews in game. Closest: $([math]::Floor($Width / 16) * 16) or $([math]::Ceiling($Width / 16) * 16)" }
if ($Height % 2) { throw "-Height needs to be an even number" }
if ($VideoChunkSeconds -lt 0) { throw "-VideoChunkSeconds can't be negative" }
$FPS = 30
$VIDEO_CHUNK_EXTRA_FRAMES = 6
# rad's /: smoothing percent and /{ contrast out of 127, 4 is about 0.03
$SMOOTH_PERCENT = 1
$CONTRAST_LEVEL = 4
# the window's quality slider uses the same steps
$QUALITIES = @{
    Basic = @{ Quality = 0.40; Smooth = $true; Contrast = $true }
    Good = @{ Quality = 0.50; Smooth = $true; Contrast = $true }
    Better = @{ Quality = 0.50; Smooth = $false; Contrast = $true }
    Best = @{ Quality = 0.60; Smooth = $false; Contrast = $false }
}

# anything passed on its own beats the quality step
$passed = $PSBoundParameters
function Set-Quality($name) {
    $picked = $QUALITIES[$name]
    if (-not $passed.ContainsKey("BinkQuality")) { $script:BinkQuality = $picked.Quality }
    if (-not $passed.ContainsKey("Smooth")) { $script:Smooth = [switch]$picked.Smooth }
    if (-not $passed.ContainsKey("Contrast")) { $script:Contrast = [switch]$picked.Contrast }
}
$quietQuality = $passed.ContainsKey("Quality") -or $passed.ContainsKey("BinkQuality")
Set-Quality $Quality
# in 288ths of the picture height, big enough to read on a little screen at an angle
$BURN_FONT_SIZE = 22
$BURN_OUTLINE = 2
# the tooltip shrinks it to its own height, this just keeps a giant poster from bloating the add-on
$POSTER_MAX_WIDTH = 256
$POSTER_MAX_HEIGHT = 384
$POSTER_EXTENSIONS = @(".png", ".jpg", ".jpeg", ".webp", ".bmp")
$PREVIEW_SECONDS = 60
$THEATER_WORKSHOP_ID = "3838107692"
$PREVIEW_START_PART = 0.1
# small movies play bigger so you can actually see them, about this tall
$PREVIEW_PLAY_HEIGHT = 720

# every step is timed from its header to the next one, and the times are listed at the end
$script:stepName = $null
$script:stepClock = $null
$script:stepTimes = New-Object System.Collections.Generic.List[object]
$script:totalClock = $null

function Format-Duration([TimeSpan]$time) {
    if ($time.TotalHours -ge 1) { return $time.ToString("h\:mm\:ss") }
    return $time.ToString("m\:ss\.f")
}

function Complete-Step {
    if (-not $script:stepName) { return }
    $time = $script:stepClock.Elapsed
    $script:stepTimes.Add([pscustomobject]@{ Name = $script:stepName; Time = $time })
    # the trailer's own steps print right above, so its line says what it's for
    $what = if ($script:stepName -eq "Trailer") { "the trailer took" } else { "took" }
    Write-Host "  $what $(Format-Duration $time)" -ForegroundColor DarkGray
    $script:stepName = $null
}

function Write-Step($text) {
    Complete-Step
    Write-Host ""
    Write-Host "== $text" -ForegroundColor Cyan
    $script:stepName = ($text -split ':')[0]
    $script:stepClock = [System.Diagnostics.Stopwatch]::StartNew()
}

function Write-Times {
    Complete-Step
    if (-not $script:totalClock) { return }
    $width = [math]::Max(5, ($script:stepTimes | ForEach-Object { $_.Name.Length } | Measure-Object -Maximum).Maximum)
    Write-Host ""
    Write-Host "Times:"
    foreach ($step in $script:stepTimes) { Write-Host ("  {0} {1,10}" -f $step.Name.PadRight($width), (Format-Duration $step.Time)) }
    Write-Host ("  {0} {1,10}" -f "Total".PadRight($width), (Format-Duration $script:totalClock.Elapsed)) -ForegroundColor Green
}

# ffmpeg prints its progress on stderr, which powershell 5 calls an error. only the exit code counts
# arguments go in as an array, loose ones get mangled (-c:v turns into "-c:" "v")
function Invoke-Ffmpeg([string[]]$Arguments) {
    $ErrorActionPreference = "Continue"
    & $Ffmpeg -hide_banner -loglevel error -stats -y @Arguments 2>&1 | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed" }
}

# same thing without the progress line, for running it hundreds of times
function Invoke-FfmpegQuiet([string[]]$Arguments) {
    $ErrorActionPreference = "Continue"
    & $Ffmpeg -hide_banner -loglevel error -nostats -y @Arguments 2>&1 | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed" }
}

# a pile of separate ffmpegs at once, one per CPU thread, for the audio chunks. each vorbis encode only uses one core.
# every argument list is one ffmpeg run, the progress line comes every 50 done
function Invoke-FfmpegMany([object[]]$ArgumentLists) {
    $quote = { param($a) if ($a -eq "") { '""' } elseif ($a -notmatch '[\s"]') { $a } else { '"' + (($a -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"' } }
    $most = [math]::Max(1, [Environment]::ProcessorCount)
    $total = $ArgumentLists.Count
    $running = New-Object System.Collections.Generic.List[object]
    $next = 0
    $done = 0
    try {
        while ($done -lt $total) {
            while ($running.Count -lt $most -and $next -lt $total) {
                $info = New-Object System.Diagnostics.ProcessStartInfo
                $info.FileName = $Ffmpeg
                $info.Arguments = (@("-hide_banner", "-loglevel", "error", "-nostats", "-y") + [string[]]$ArgumentLists[$next] | ForEach-Object { & $quote "$_" }) -join " "
                $info.UseShellExecute = $false
                $info.CreateNoWindow = $true
                $info.RedirectStandardError = $true
                $process = [System.Diagnostics.Process]::Start($info)
                $running.Add([pscustomobject]@{ Process = $process; Errors = $process.StandardError.ReadToEndAsync() })
                $next++
            }
            $finished = @($running | Where-Object { $_.Process.HasExited })
            if ($finished.Count -eq 0) { Start-Sleep -Milliseconds 20; continue }
            foreach ($job in $finished) {
                [void]$running.Remove($job)
                $job.Process.WaitForExit()
                if ($job.Process.ExitCode -ne 0) { throw "ffmpeg failed: $($job.Errors.Result.Trim())" }
                $job.Process.Dispose()
                $done++
                if ($done % 50 -eq 0 -or $done -eq $total) { Write-Host "  $done of $total" }
            }
        }
    }
    finally {
        foreach ($job in $running) { if (-not $job.Process.HasExited) { $job.Process.Kill() } }
    }
}

# /L-1 no audio in the bink, /O overwrite, /# run unattended and close when it's done
# /Q quality sizes the bink by the picture, the automatic rate goes by the input file's bitrate
# built when rad runs, the wizard can set -BinkQuality after the script starts
function Get-RadSwitches {
    $switches = @("/L-1")
    if ($BinkQuality -gt 0) { $switches += "/Q$([math]::Max(0.001, $BinkQuality).ToString([System.Globalization.CultureInfo]::InvariantCulture))" }
    if ($Smooth) { $switches += "/:$SMOOTH_PERCENT" }
    if ($Contrast) { $switches += "/{$CONTRAST_LEVEL" }
    return ($switches + @("/O", "/#")) -join " "
}
# window style 7 starts it minimized and leaves focus where it is, so it can't catch your typing
function Invoke-Rad($source, $target) {
    $exitCode = (New-Object -ComObject WScript.Shell).Run("`"$Rad`" bink2c `"$source`" `"$target`" $(Get-RadSwitches)", 7, $true)
    if ($exitCode -ne 0 -or -not (Test-Path -LiteralPath $target)) { throw "RAD Video Tools failed (exit code $exitCode)" }
}

# bink 2 header: KB2?, file size, frames, max frame size, ?, width, height, fps numerator, fps denominator
function Read-BinkHeader($path) {
    $header = New-Object byte[] 36
    $stream = [System.IO.File]::OpenRead($path)
    try { [void]$stream.Read($header, 0, 36) } finally { $stream.Close() }
    $binkWidth = [BitConverter]::ToUInt32($header, 20)
    $binkHeight = [BitConverter]::ToUInt32($header, 24)
    if ($binkWidth -ne $Width -or $binkHeight -ne $Height) { throw "Bink came out ${binkWidth}x$binkHeight, expected ${Width}x$Height" }
    return @{
        Frames = [BitConverter]::ToUInt32($header, 8)
        Fps = [BitConverter]::ToUInt32($header, 28) / [BitConverter]::ToUInt32($header, 32)
    }
}

function Write-TextFile($path, $text) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    # no BOM, kahlua and the script parser don't want one
    [System.IO.File]::WriteAllText($path, $text + "`n", (New-Object System.Text.UTF8Encoding $false))
}

function Read-Answer($question, $default) {
    $answer = (Read-Host "$question [$default]").Trim()
    if ($answer) { return $answer }
    return $default
}

function Find-Video($folder, $baseName) {
    foreach ($extension in @(".mp4", ".mkv", ".mov", ".avi", ".webm", ".m4v")) {
        $path = Join-Path $folder "$baseName$extension"
        if (Test-Path -LiteralPath $path) { return $path }
    }
    return $null
}

# 1:23:45, 12:30 or 90. the clock ones are read right to left so 12:30 is minutes
function ConvertTo-Seconds($text) {
    $seconds = 0.0
    foreach ($part in $text.Trim().Split(':')) {
        $number = 0.0
        if (-not [double]::TryParse($part, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$number)) {
            throw "-PreviewStart $text isn't a time, use 1:23:45, 12:30 or seconds"
        }
        $seconds = $seconds * 60 + $number
    }
    return $seconds
}

function Format-Size($bytes) {
    if ($bytes -ge 1GB) { return "{0:N1} GB" -f ($bytes / 1GB) }
    if ($bytes -lt 10MB) { return "{0:N1} MB" -f ($bytes / 1MB) }
    return "{0:N0} MB" -f ($bytes / 1MB)
}

function Find-Poster($folder, $baseName) {
    foreach ($name in @("$baseName-poster", "movie-poster")) {
        foreach ($extension in $POSTER_EXTENSIONS) {
            $path = Join-Path $folder "$name$extension"
            if (Test-Path -LiteralPath $path) { return $path }
        }
    }
    return $null
}

# shrinks it to fit, small ones stay the size they are. the quotes keep ffmpeg from splitting on the commas
function Save-Poster($source, $target) {
    New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
    $fit = "scale='min(iw,$POSTER_MAX_WIDTH)':'min(ih,$POSTER_MAX_HEIGHT)':force_original_aspect_ratio=decrease"
    Invoke-FfmpegQuiet @("-i", $source, "-vf", $fit, "-frames:v", "1", "-update", "1", $target)
}

# returns the number picked, Enter takes the default
function Read-Choice($question, [string[]]$options, [int]$default = 1) {
    Write-Host ""
    Write-Host $question
    for ($i = 0; $i -lt $options.Count; $i++) { Write-Host "  $($i + 1). $($options[$i])" }
    while ($true) {
        $answer = (Read-Host "Pick a number [$default]").Trim()
        if (-not $answer) { return $default }
        $picked = 0
        if ([int]::TryParse($answer, [ref]$picked) -and $picked -ge 1 -and $picked -le $options.Count) { return $picked }
        Write-Host "  That's not one of the choices"
    }
}

# "2,3" or "all", nothing picks nothing. only numbers from allowed count
function Read-Numbers($question, [int[]]$allowed) {
    while ($true) {
        $answer = (Read-Host $question).Trim()
        if (-not $answer) { return @() }
        if ($answer -match '^(?i)all$') { return $allowed }
        $numbers = @()
        $good = $true
        foreach ($part in ($answer -split '[,\s]+' | Where-Object { $_ })) {
            $number = 0
            if (-not [int]::TryParse($part, [ref]$number) -or $allowed -notcontains $number) { $good = $false; break }
            if ($numbers -notcontains $number) { $numbers += $number }
        }
        if ($good) { return $numbers }
        Write-Host "  Pick from $($allowed -join ', '), like $($allowed[0]),$($allowed[-1]), or all"
    }
}

function Read-ExistingPath($question) {
    while ($true) {
        $answer = (Read-Host $question).Trim().Trim('"')
        if ($answer -and (Test-Path -LiteralPath $answer)) { return $answer }
        Write-Host "  Nothing there"
    }
}

function Read-BinkJobs {
    $cores = [Environment]::ProcessorCount
    $most = [math]::Max(1, [math]::Min(64, $cores))
    Write-Host ""
    Write-Host "How many video chunks should RAD compress at once? More finishes sooner but uses more CPU and memory."
    Write-Host "  this PC has $cores threads, 3 or 4 is a good start"
    $jobs = 0
    while ($true) {
        $answer = Read-Answer "Concurrent jobs, 1 to $most" "1"
        if ([int]::TryParse($answer, [ref]$jobs) -and $jobs -ge 1 -and $jobs -le $most) { return $jobs }
        Write-Host "  That needs to be a number from 1 to $most"
    }
}

function Read-Quality {
    $names = @("Basic", "Good", "Better", "Best")
    $choices = @(
        "Basic   smallest add-on, softest picture",
        "Good    default",
        "Better  sharper, no smoothing",
        "Best    sharpest and biggest"
    )
    Set-Quality $names[(Read-Choice "Picture quality?" $choices 2) - 1]
}

function Read-YesNo($question) {
    return (Read-Answer "$question (y/n)" "n") -match '^[Yy]'
}

function Read-Boost($question) {
    $boost = 0.0
    while ($true) {
        $answer = Read-Answer $question "0"
        if ([double]::TryParse($answer, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$boost)) { return $boost }
        Write-Host "  That needs to be a number"
    }
}

# old add-ons are just the mod folder, new ones are a whole workshop item with the mod inside
function Get-ModDir($folder, $modId) {
    $item = Join-Path $folder $modId
    if ((Test-Path -LiteralPath (Join-Path $item "42")) -or ($LocalMod -and -not (Test-Path -LiteralPath (Join-Path $item "Contents")))) { return $item }
    return Join-Path $item "Contents\mods\$modId"
}

# movie add-ons already made in a folder, the ones a trailer can go into
function Find-MovieAddOns($folder) {
    if (-not (Test-Path -LiteralPath $folder)) { return @() }
    foreach ($dir in Get-ChildItem -LiteralPath $folder -Directory -Filter "JimsMovies_*") {
        $id = $dir.Name.Substring("JimsMovies_".Length)
        $modDir = Get-ModDir $folder $dir.Name
        $registration = Join-Path $modDir "42\media\lua\shared\$($dir.Name)\JimsMovies$id.lua"
        if ((Test-Path -LiteralPath $registration) -and (Get-Content -LiteralPath $registration -Raw) -match 'registerMovie\(') {
            [pscustomobject]@{ Id = $id; Dir = $modDir; Registration = $registration }
        }
    }
}

function Format-Memory($sampleRate, $channels, $seconds) {
    $megabytes = $sampleRate * $channels * 2 * $seconds / 1MB
    if ($megabytes -ge 1024) { return "{0:N1} GB" -f ($megabytes / 1024) }
    return "{0:N0} MB" -f $megabytes
}

function Get-AudioTrackLabels($path) {
    $probe = (& $Ffprobe -v error -select_streams a -show_entries "stream=channels:stream_tags=language,title" -of json $path) -join "`n" | ConvertFrom-Json
    foreach ($stream in @($probe.streams)) {
        if (-not $stream) { continue }
        $parts = @()
        if ($stream.tags -and $stream.tags.title) { $parts += $stream.tags.title }
        if ($stream.tags -and $stream.tags.language) { $parts += $stream.tags.language }
        $parts += "$($stream.channels) channels"
        $parts -join ", "
    }
}

# Label and Usable for each subtitle track. libass only does text, so blu-ray and dvd picture subtitles are out
function Get-SubtitleTracks($path) {
    $probe = (& $Ffprobe -v error -select_streams s -show_entries "stream=codec_name:stream_tags=language,title:stream_disposition=forced" -of json $path) -join "`n" | ConvertFrom-Json
    foreach ($stream in @($probe.streams)) {
        if (-not $stream) { continue }
        $usable = $IMAGE_SUBTITLE_CODECS -notcontains $stream.codec_name
        $parts = @()
        $parts += if ($stream.tags -and $stream.tags.language) { $stream.tags.language } else { "unknown language" }
        if ($stream.tags -and $stream.tags.title) { $parts += $stream.tags.title }
        if ($stream.disposition -and $stream.disposition.forced -eq 1) { $parts += "forced, only the foreign bits" }
        $parts += if ($usable) { $stream.codec_name } else { "picture subtitles, can't use" }
        [pscustomobject]@{ Label = $parts -join ", "; Usable = $usable }
    }
}

$IMAGE_SUBTITLE_CODECS = @("hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle", "xsub", "dvb_teletext")
$SUBTITLE_EXTENSIONS = @(".srt", ".ass", ".ssa", ".vtt")

if (-not $Video) {
    if (-not $Ask) { throw "Need a -Video, or use -Ask to get asked for one" }
    $Video = (Read-Host "Video file (you can drag it into this window)").Trim().Trim('"')
}
if (-not (Test-Path -LiteralPath $Video)) { throw "No video at $Video" }
$Video = (Resolve-Path -LiteralPath $Video).Path
$posterOnly = $POSTER_EXTENSIONS -contains [System.IO.Path]::GetExtension($Video).ToLower()
if ($DescriptionFile) {
    if (-not (Test-Path -LiteralPath $DescriptionFile)) { throw "No description at $DescriptionFile" }
    $Description = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $DescriptionFile).Path)
}
$newDescription = $PSBoundParameters.ContainsKey("Description") -or [bool]$DescriptionFile
$defaultOutDir = Join-Path $env:USERPROFILE "Zomboid\Workshop"
if ($LocalMod) {
    $defaultOutDir = Join-Path $env:USERPROFILE "Zomboid\mods"
    if (-not $PSBoundParameters.ContainsKey("OutDir")) { $OutDir = $defaultOutDir }
}
if (-not $Ask -and -not $PSBoundParameters.ContainsKey("OutDir") -and -not (Test-Path -LiteralPath (Split-Path -Parent $defaultOutDir))) {
    throw "No Zomboid folder at $(Split-Path -Parent $defaultOutDir), pass -OutDir with where the add-on should go"
}

if (-not $Rad) {
    $radOnPath = Get-Command "radvideo64.exe" -ErrorAction SilentlyContinue
    if ($radOnPath) { $Rad = $radOnPath.Source }
}
if (-not $Rad) {
    foreach ($programFiles in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if ($programFiles -and (Test-Path -LiteralPath (Join-Path $programFiles "RADVideo\radvideo64.exe"))) {
            $Rad = Join-Path $programFiles "RADVideo\radvideo64.exe"
            break
        }
    }
}
if (-not $posterOnly -and (-not $Rad -or -not (Test-Path -LiteralPath $Rad))) {
    $radMissing = "Can't find RAD Video Tools. It's a free download from https://www.radgametools.com/bnkdown.htm"
    if (-not $Ask) { throw "$radMissing, or pass -Rad with the path to radvideo64.exe" }
    Write-Host $radMissing
    $Rad = Read-ExistingPath "Path to radvideo64.exe once it's installed"
}
if (-not (Get-Command $Ffmpeg -ErrorAction SilentlyContinue)) {
    $ffmpegMissing = "Can't find ffmpeg. Get it from https://ffmpeg.org/download.html"
    if (-not $Ask) { throw "$ffmpegMissing and put it on the PATH, or pass -Ffmpeg and -Ffprobe with the full paths" }
    Write-Host $ffmpegMissing
    $Ffmpeg = Read-ExistingPath "Path to ffmpeg.exe once it's installed"
    $besideFfmpeg = Join-Path (Split-Path -Parent $Ffmpeg) "ffprobe.exe"
    if (Test-Path -LiteralPath $besideFfmpeg) { $Ffprobe = $besideFfmpeg }
}
if (-not (Get-Command $Ffprobe -ErrorAction SilentlyContinue)) {
    if (-not $Ask) { throw "Can't find ffprobe, it comes with ffmpeg. Pass -Ffprobe with the full path" }
    $Ffprobe = Read-ExistingPath "Path to ffprobe.exe, it comes with ffmpeg"
}

# a picture on its own goes into a movie add-on that's already made
if ($posterOnly) {
    if (-not $Id) {
        if (-not $Ask) { throw "Pass -Id with the movie add-on the poster goes in" }
        if (-not $PSBoundParameters.ContainsKey("OutDir")) { $OutDir = Split-Path -Parent $Video }
        $addOns = @(Find-MovieAddOns $OutDir)
        if ($addOns.Count -eq 0) { throw "No movie add-ons next to $([System.IO.Path]::GetFileName($Video)) to put the poster in" }
        $Id = $addOns[(Read-Choice "Which movie is this poster for?" @($addOns | ForEach-Object { "JimsMovies_$($_.Id)" })) - 1].Id
    }
    $modDir = Get-ModDir $OutDir "JimsMovies_$Id"
    $registration = Join-Path $modDir "42\media\lua\shared\JimsMovies_$Id\JimsMovies$Id.lua"
    if (-not (Test-Path -LiteralPath $registration)) { throw "No movie add-on at $modDir, make the movie first or check -Id" }
    $posterName = "JimsMovies_${Id}_Poster.png"
    Save-Poster $Video (Join-Path $modDir "common\media\textures\$posterName")
    $posterLine = "poster = `"media/textures/$posterName`","
    $text = (Get-Content -LiteralPath $registration -Raw).TrimEnd()
    if ($text -match '(?m)^\s*poster = ') { $text = $text -replace '(?m)^(\s*)poster = .*$', "`${1}$posterLine" }
    else { $text = $text -replace '(?m)^(\s*)(seconds = .*,)\s*$', "`${1}`${2}`n`${1}$posterLine" }
    Write-TextFile $registration $text
    Write-Host ""
    Write-Host "Added the poster to $modDir" -ForegroundColor Green
    exit 0
}
if ($Preview -and $Trailer) { throw "-Preview is for the movie, preview the trailer by dragging it in as the movie" }
if ($PreviewStart -and -not $Preview) { throw "-PreviewStart goes with -Preview" }
if ($Poster -and -not $Trailer) {
    if (-not (Test-Path -LiteralPath $Poster)) { throw "No poster at $Poster" }
    $Poster = (Resolve-Path -LiteralPath $Poster).Path
}

if ($AudioTrack -gt 0 -and -not $Trailer) {
    $audioTrackCount = @(Get-AudioTrackLabels $Video).Count
    if ($AudioTrack -gt $audioTrackCount) { throw "-AudioTrack $AudioTrack but the movie only has $audioTrackCount audio track(s)" }
}
$audioScript = Join-Path $PSScriptRoot "Make-JimsAudio.ps1"
$loudnessScript = Join-Path $PSScriptRoot "JimsLoudness.ps1"
if (($ExtraAudioTrack -gt 0 -or $AllAudio -or $AudioTracks) -and -not $Trailer) {
    if (-not (Test-Path -LiteralPath $audioScript)) { throw "Make-JimsAudio.ps1 needs to be next to this script for other audio tracks" }
    $audioTrackCount = @(Get-AudioTrackLabels $Video).Count
    if ($ExtraAudioTrack -gt $audioTrackCount) { throw "-ExtraAudioTrack $ExtraAudioTrack but the movie only has $audioTrackCount audio track(s)" }
    # the extra tracks leave out the one the movie plays, so that one has to be known
    if ($AudioTrack -le 0 -and $audioTrackCount -gt 1 -and -not $Ask) { $AudioTrack = 1 }
    if ($ExtraAudioTrack -gt 0 -and $ExtraAudioTrack -eq $AudioTrack) { throw "-ExtraAudioTrack is the same track the movie already plays" }
}

# checked now so a typo doesn't turn up after hours of bink
$captionsScript = Join-Path $PSScriptRoot "Make-JimsCaptions.ps1"
if ($CaptionPicks -and -not $Trailer) {
    if (-not (Test-Path -LiteralPath $captionsScript)) { throw "Make-JimsCaptions.ps1 needs to be next to this script for -CaptionPicks" }
    foreach ($entry in ($CaptionPicks -split '\|' | Where-Object { $_.Trim() })) {
        $parts = $entry.Split([char[]]@('*'), 2)
        if ($parts.Count -ne 2 -or $parts[0].Trim() -notmatch '^\d+$') { throw "-CaptionPicks has $entry, it should be track*file" }
        if (-not (Test-Path -LiteralPath $parts[1].Trim())) { throw "No subtitles at $($parts[1].Trim())" }
    }
}
$captionTracks = @()
if ($Captions -and -not $Trailer) {
    if (-not (Test-Path -LiteralPath $captionsScript)) { throw "Make-JimsCaptions.ps1 needs to be next to this script for -Captions" }
    if (-not (Test-Path -LiteralPath $Captions)) { throw "No subtitles at $Captions" }
    $Captions = (Resolve-Path -LiteralPath $Captions).Path
    $captionTracks = @(Get-SubtitleTracks $Captions)
    if ($captionTracks.Count -eq 0) { throw "No subtitle tracks in $([System.IO.Path]::GetFileName($Captions))" }
    if (-not $AllCaptions) {
        if ($CaptionTrack -gt $captionTracks.Count) { throw "-CaptionTrack $CaptionTrack but there's only $($captionTracks.Count) subtitle track(s)" }
        if ($CaptionTrack -le 0 -and $captionTracks.Count -eq 1) { $CaptionTrack = 1 }
        if ($CaptionTrack -le 0 -and -not $Ask) {
            throw "$([System.IO.Path]::GetFileName($Captions)) has $($captionTracks.Count) subtitle tracks, pick one with -CaptionTrack or use -AllCaptions"
        }
        if ($CaptionTrack -gt 0 -and -not $captionTracks[$CaptionTrack - 1].Usable) {
            throw "Subtitle track $CaptionTrack is picture subtitles, not text. Turn it into an srt with Subtitle Edit's OCR first"
        }
    }
}

$burnTracks = @()
if ($BurnSubtitles -and -not $Trailer) {
    if (-not (Test-Path -LiteralPath $BurnSubtitles)) { throw "No subtitles at $BurnSubtitles" }
    $BurnSubtitles = (Resolve-Path -LiteralPath $BurnSubtitles).Path
    $burnTracks = @(Get-SubtitleTracks $BurnSubtitles)
    if ($burnTracks.Count -eq 0) { throw "No subtitle tracks in $([System.IO.Path]::GetFileName($BurnSubtitles))" }
    if ($BurnTrack -gt $burnTracks.Count) { throw "-BurnTrack $BurnTrack but there's only $($burnTracks.Count) subtitle track(s)" }
    if ($BurnTrack -le 0 -and $burnTracks.Count -eq 1) { $BurnTrack = 1 }
    if ($BurnTrack -le 0 -and -not $Ask) {
        throw "$([System.IO.Path]::GetFileName($BurnSubtitles)) has $($burnTracks.Count) subtitle tracks, pick one with -BurnTrack"
    }
    if ($BurnTrack -gt 0 -and -not $burnTracks[$BurnTrack - 1].Usable) {
        throw "Subtitle track $BurnTrack is picture subtitles, not text. Turn it into an srt with Subtitle Edit's OCR first"
    }
}

$trailerVideo = $null
if ($Ask) {
    if ($Trailer) { throw "-Trailer doesn't go with -Ask. Drag the movie, a trailer next to it gets picked up" }
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    if (-not $PSBoundParameters.ContainsKey("OutDir")) { $OutDir = Split-Path -Parent $Video }
    $videoFolder = Split-Path -Parent $Video
    $videoBase = [System.IO.Path]::GetFileNameWithoutExtension($Video)

    if ($videoBase -match '^(.+)-trailer$') {
        $movieBase = $Matches[1]
        $movieFile = Find-Video $videoFolder $movieBase
        # forgot the trailer? drag it on its own and it goes into the movie add-on that's already made
        $addOns = @(Find-MovieAddOns $OutDir)
        if ($addOns.Count -gt 0) {
            $choices = @($addOns | ForEach-Object { "Add it to JimsMovies_$($_.Id)" })
            if ($movieFile) { $choices += "Make $([System.IO.Path]::GetFileName($movieFile)) again with this trailer" }
            Write-Host ""
            Write-Host "$([System.IO.Path]::GetFileName($Video)) looks like a trailer" -ForegroundColor Green
            $picked = Read-Choice "What should it do?" $choices
            if ($picked -le $addOns.Count) {
                $addOn = $addOns[$picked - 1]
                $Trailer = $true
                $Id = $addOn.Id
            }
        }
        if (-not $Trailer) {
            if (-not $movieFile) { throw "$([System.IO.Path]::GetFileName($Video)) looks like a trailer and there's no $movieBase video or movie add-on next to it" }
            $Video = $movieFile
            $videoBase = $movieBase
        }
    }
}

if ($Ask -and $Trailer) {
    # match the movie that's already there instead of asking again
    $registrationText = Get-Content -LiteralPath $addOn.Registration -Raw
    if (-not $PSBoundParameters.ContainsKey("Width") -and $registrationText -match 'width = (\d+)') { $Width = [int]$Matches[1] }
    if (-not $PSBoundParameters.ContainsKey("Height") -and $registrationText -match 'height = (\d+)') { $Height = [int]$Matches[1] }
    $movieSound = Get-ChildItem -LiteralPath (Join-Path $addOn.Dir "common\media\sound") -Filter "*.ogg" -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch '_trailer' } | Select-Object -First 1
    if ($movieSound -and -not $SmallAudio) {
        $audioInfo = (& $Ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate,channels -of csv=p=0 $movieSound.FullName) -split ','
        if ($SampleRate -le 0) { $SampleRate = [int]$audioInfo[0] }
        if (-not $Mono -and [int]$audioInfo[1] -eq 1) { $Mono = $true }
    }

    $audioText = ""
    if ($SampleRate -gt 0) { $audioText = ", $(if ($Mono) { 'mono' } else { 'stereo' }) $SampleRate Hz" }
    Write-Host ""
    Write-Host "Adding the trailer to JimsMovies_$Id at ${Width}x$Height$audioText, matching the movie" -ForegroundColor Green
    $trailerHasSound = [bool](& $Ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of csv=p=0 $Video)
    if ($trailerHasSound -and -not $PSBoundParameters.ContainsKey("Normalize")) { $Normalize = [switch](Read-YesNo "Even out the loudness? Takes a few extra minutes") }
    if ($trailerHasSound -and -not $Normalize -and -not $PSBoundParameters.ContainsKey("AudioGain")) { $AudioGain = Read-Boost "Trailer audio boost in dB" }
    if ($VideoChunkSeconds -gt 0 -and -not $PSBoundParameters.ContainsKey("BinkJobs")) { $BinkJobs = Read-BinkJobs }
    if (-not $quietQuality) { Read-Quality }

    if (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $addOn.Registration) "JimsMovies${Id}_Trailer.lua")) {
        Write-Host ""
        if ((Read-Answer "JimsMovies_$Id already has a trailer. Replace it? (y/n)" "n") -notmatch '^[Yy]') {
            Write-Host "Nothing made."
            exit 0
        }
    }
}
elseif ($Ask) {
    $trailerVideo = Find-Video $videoFolder "$videoBase-trailer"
    if (-not $trailerVideo) { $trailerVideo = Find-Video $videoFolder "movie-trailer" }

    $sourceSeconds = [double]::Parse((& $Ffprobe -v error -show_entries format=duration -of csv=p=0 $Video), $culture)
    $sourceSize = (& $Ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x $Video)
    $movieHasSound = [bool](& $Ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of csv=p=0 $Video)
    $trailerHasSound = $trailerVideo -and [bool](& $Ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of csv=p=0 $trailerVideo)
    $hasSound = $movieHasSound -or $trailerHasSound
    Write-Host ""
    Write-Host "Movie: $([System.IO.Path]::GetFileName($Video)), $sourceSize, $([timespan]::FromSeconds([math]::Round($sourceSeconds)).ToString())"
    if ($trailerVideo) { Write-Host "Found $([System.IO.Path]::GetFileName($trailerVideo)), it'll be the trailer" -ForegroundColor Green }
    else { Write-Host "No trailer found, it would be named $videoBase-trailer" -ForegroundColor Yellow }
    if (-not $Poster) { $Poster = Find-Poster $videoFolder $videoBase }
    if ($Poster) { Write-Host "Found $([System.IO.Path]::GetFileName($Poster)), it'll be the poster" -ForegroundColor Green }
    else { Write-Host "No poster found, it would be named $videoBase-poster.png" -ForegroundColor Yellow }
    Write-Host ""

    if (-not $Name) { $Name = Read-Answer "Movie name for the menu" $videoBase }
    if (-not $Id) { $Id = ($Name -replace '[^A-Za-z0-9]', '') }
    while ($Id -notmatch '^[A-Za-z][A-Za-z0-9]*$') {
        $Id = (Read-Host "Short code name for the files, letters and numbers, starting with a letter").Trim()
    }

    if (-not $Genre) {
        $genres = @("", "action", "comedy", "drama", "horror", "scifi")
        $Genre = $genres[(Read-Choice "Genre?" @("None", "Action", "Comedy", "Drama", "Horror", "Sci-fi")) - 1]
    }

    if (-not $PSBoundParameters.ContainsKey("Width") -and -not $PSBoundParameters.ContainsKey("Height")) {
        $sizes = @(@(256, 144), @(432, 240), @(640, 360), @(848, 480), @(960, 540), @(1280, 720), @(1920, 1080))
        $sizeChoices = @($sizes | ForEach-Object { "$($_[1])p ($($_[0])x$($_[1]))" })
        $sizeChoices[1] += "  default"
        $size = $sizes[(Read-Choice "Movie size?" $sizeChoices 2) - 1]
        $Width, $Height = $size[0], $size[1]
    }

    if ($VideoChunkSeconds -gt 0 -and -not $PSBoundParameters.ContainsKey("BinkJobs")) { $BinkJobs = Read-BinkJobs }
    if (-not $quietQuality) { Read-Quality }

    if ($movieHasSound -and $AudioTrack -le 0) {
        $audioLabels = @(Get-AudioTrackLabels $Video)
        if ($audioLabels.Count -gt 1) {
            $AudioTrack = Read-Choice "Which audio track?" $audioLabels
            if (-not $AudioTracks -and $ExtraAudioTrack -le 0 -and -not $AllAudio -and (Test-Path -LiteralPath $audioScript)) {
                Write-Host ""
                Write-Host "Other audio tracks players can switch to?"
                $others = @()
                for ($i = 1; $i -le $audioLabels.Count; $i++) {
                    if ($i -eq $AudioTrack) { continue }
                    $others += $i
                    Write-Host "  $i. $($audioLabels[$i - 1])"
                }
                $AudioTracks = (Read-Numbers "Track numbers like $($others[0]), several like $($others -join ','), all, or Enter for none" $others) -join ","
            }
        }
    }

    if ($hasSound -and -not $SmallAudio) {
        if (-not $Mono -and (Read-Choice "Sound?" @("Stereo", "Mono")) -eq 2) { $Mono = $true }
        if ($SampleRate -le 0) {
            $channels = if ($Mono) { 1 } else { 2 }
            $rates = @(11025, 22050, 44100, 48000)
            $rateChoices = @($rates | ForEach-Object { "$_, up to $(Format-Memory $_ $channels $sourceSeconds) of memory" })
            $rateChoices[2] += "  default"
            $SampleRate = $rates[(Read-Choice "Sound quality?" $rateChoices 3) - 1]
        }
    }

    if ($hasSound) { Write-Host "" }
    if ($hasSound -and -not $PSBoundParameters.ContainsKey("Normalize")) { $Normalize = [switch](Read-YesNo "Even out the loudness? Takes a few extra minutes") }
    if (-not $Normalize) {
        if ($movieHasSound -and -not $PSBoundParameters.ContainsKey("AudioGain")) { $AudioGain = Read-Boost "Movie audio boost in dB" }
        if ($trailerHasSound -and -not $PSBoundParameters.ContainsKey("TrailerAudioGain")) { $TrailerAudioGain = Read-Boost "Trailer audio boost in dB" }
    }

    # subtitles can come from the movie's own subtitle tracks or a subtitle file named like the movie
    if ($BurnSubtitles -and $BurnTrack -le 0) {
        $BurnTrack = Read-Choice "Which subtitles to burn in?" @($burnTracks | ForEach-Object { $_.Label })
        if (-not $burnTracks[$BurnTrack - 1].Usable) { throw "That's picture subtitles, not text. Turn it into an srt with Subtitle Edit's OCR first" }
    }
    elseif ($Captions -and -not $AllCaptions -and $CaptionTrack -le 0) {
        $CaptionTrack = Read-Choice "Which subtitles for the caption track?" @($captionTracks | ForEach-Object { $_.Label })
        if (-not $captionTracks[$CaptionTrack - 1].Usable) { throw "That's picture subtitles, not text. Turn it into an srt with Subtitle Edit's OCR first" }
    }
    elseif (-not $BurnSubtitles -and -not $Captions -and -not $CaptionPicks) {
        $choices = @()
        foreach ($track in @(Get-SubtitleTracks $Video)) {
            $choices += [pscustomobject]@{ Path = $Video; Track = $choices.Count + 1; Label = "From the movie: $($track.Label)"; Usable = $track.Usable }
        }
        foreach ($file in Get-ChildItem -LiteralPath $videoFolder -File -Filter "$videoBase*") {
            if ($SUBTITLE_EXTENSIONS -contains $file.Extension.ToLower()) {
                $choices += [pscustomobject]@{ Path = $file.FullName; Track = 1; Label = $file.Name; Usable = $true }
            }
        }
        if ($choices.Count -gt 0) {
            $ways = @("None", "Burn one into the video, it can't be turned off", "Caption tracks players can turn on in the movie window")
            $way = Read-Choice "Subtitles?" $ways 3
            if ($way -eq 2) {
                $choice = $choices[(Read-Choice "Which subtitles to burn in?" @($choices | ForEach-Object { $_.Label })) - 1]
                if ($choice.Usable) { $BurnSubtitles = $choice.Path; $BurnTrack = $choice.Track }
                else { Write-Host "  that's picture subtitles, not text, so no subtitles. Subtitle Edit's OCR can turn them into an srt" -ForegroundColor Yellow }
            }
            elseif ($way -eq 3) {
                Write-Host ""
                Write-Host "Which ones?"
                $usable = @()
                for ($i = 1; $i -le $choices.Count; $i++) {
                    $note = if ($choices[$i - 1].Usable) { $usable += $i; "" } else { "  (picture subtitles, can't use)" }
                    Write-Host "  $i. $($choices[$i - 1].Label)$note"
                }
                $numbers = @(Read-Numbers "Numbers like 1,2, all, or Enter for none" $usable)
                if ($numbers.Count -gt 0) { $CaptionPicks = (@($numbers | ForEach-Object { "$($choices[$_ - 1].Track)*$($choices[$_ - 1].Path)" })) -join "|" }
            }
        }
    }

    $existing = Join-Path $OutDir "JimsMovies_$Id"
    if (-not $Preview -and (Test-Path -LiteralPath $existing)) {
        Write-Host ""
        if ((Read-Answer "$existing is already there. Replace its files? (y/n)" "n") -notmatch '^[Yy]') {
            Write-Host "Nothing made."
            exit 0
        }
    }
    # one that's already there keeps the layout it has
    elseif (-not $Preview -and -not $PSBoundParameters.ContainsKey("LocalMod")) {
        $LocalMod = [switch]((Read-Choice "Make it a workshop item or a local mod?" @(
            "Workshop item, ready to upload, put it in Zomboid\Workshop",
            "Local mod, just to play yourself, put it in Zomboid\mods")) -eq 2)
    }
    $existingLocal = (Test-Path -LiteralPath $existing) -and -not (Test-Path -LiteralPath (Join-Path $existing "Contents"))
    if (-not $Preview -and -not $LocalMod -and -not $existingLocal -and -not $newDescription) {
        $Description = (Read-Host "Description for the workshop page, Enter to skip").Trim()
        $newDescription = [bool]$Description
    }
}

if (-not $Ask -and $TrailerFile) {
    if (-not (Test-Path -LiteralPath $TrailerFile)) { throw "No trailer at $TrailerFile" }
    $trailerVideo = (Resolve-Path -LiteralPath $TrailerFile).Path
}

if (-not $Name -and -not $Trailer) {
    $default = [System.IO.Path]::GetFileNameWithoutExtension($Video)
    $Name = Read-Host "Movie name for the menu [$default]"
    if (-not $Name) { $Name = $default }
}
if (-not $Id) { $Id = ($Name -replace '[^A-Za-z0-9]', '') }
if (-not $Id -or $Id -notmatch '^[A-Za-z]') { throw "Need an -Id that starts with a letter, letters and numbers only" }

$movieId = "JimsMovies_$Id"
$modId = "JimsMovies_$Id"
$fileBase = $Id.ToLower()
$fileStem = "JimsMovies$Id"
$modDir = Get-ModDir $OutDir $modId
$itemDir = Join-Path $OutDir $modId
$isWorkshopItem = $modDir -ne $itemDir
if ($Trailer) {
    if (-not (Test-Path -LiteralPath $modDir)) { throw "No add-on at $modDir, make the movie first or check -Id" }
    $featureId = $movieId
    $movieId = "${movieId}_Trailer"
    $fileBase = "${fileBase}_trailer"
    $fileStem = "${fileStem}_Trailer"
}
$luaDir = Join-Path $modDir "42\media\lua\shared\$modId"
$mediaDir = Join-Path $modDir "common\media"
$bk2 = Join-Path $mediaDir "videos\$fileBase.bk2"
$ogg = Join-Path $mediaDir "sound\$fileBase.ogg"

if ($Preview) { Write-Host "Previewing $([System.IO.Path]::GetFileName($Video)), nothing goes in the mod" }
else {
    Write-Host "Making $modId from $([System.IO.Path]::GetFileName($Video))"
    if (-not $Trailer) { Write-Host "  menu name: $Name" }
    Write-Host "  add-on folder: $itemDir"
}
if (-not $Trailer -and -not $Preview -and (Test-Path -LiteralPath $modDir)) { Write-Host "  that folder's already there, files in it get replaced" -ForegroundColor Yellow }

$work = Join-Path ([System.IO.Path]::GetTempPath()) ("jimsmovies_" + [guid]::NewGuid().ToString("N"))
# the clock starts once the questions are answered
$script:totalClock = [System.Diagnostics.Stopwatch]::StartNew()
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $posterLine = ""
    if (-not $Trailer -and -not $Preview) {
        $posterName = "JimsMovies_${Id}_Poster.png"
        $posterTarget = Join-Path $mediaDir "textures\$posterName"
        if ($Poster) {
            Write-Step "Poster"
            Save-Poster $Poster $posterTarget
            Write-Host "  $([System.IO.Path]::GetFileName($Poster))"
        }
        # making the movie again without one keeps the poster it already had
        elseif (Test-Path -LiteralPath $posterTarget) { Write-Host "  keeping the poster that's already there" }
        if (Test-Path -LiteralPath $posterTarget) { $posterLine = "`n    poster = `"media/textures/$posterName`"," }
    }

    $burnFilter = ""
    if ($BurnSubtitles -and -not $Trailer) {
        Write-Step "Subtitles to burn in"
        # ffmpeg's filter options choke on windows paths, so they go into the work folder as burn.ass and get used by name
        $burnArguments = @("-i", $BurnSubtitles, "-map", "0:s:$($BurnTrack - 1)", "-c:s", "ass", (Join-Path $work "burn.ass"))
        # old subtitle files that aren't utf8 fail, those are nearly always CP1252
        try { Invoke-FfmpegQuiet $burnArguments }
        catch {
            Write-Host "  not utf8, trying CP1252" -ForegroundColor Yellow
            Invoke-FfmpegQuiet (@("-sub_charenc", "CP1252") + $burnArguments)
        }
        $burnCodec = (& $Ffprobe -v error -select_streams "s:$($BurnTrack - 1)" -show_entries stream=codec_name -of csv=p=0 $BurnSubtitles | Select-Object -First 1)
        $styles = @()
        if ($BurnFont) { $styles += "FontName=$($BurnFont -replace "[',]", '')" }
        # plain subtitles come out tiny and thin on a low res screen, .ass ones were styled on purpose so they're left alone
        if ($burnCodec -notin @("ass", "ssa")) { $styles += @("FontSize=$BURN_FONT_SIZE", "Outline=$BURN_OUTLINE", "Shadow=0") }
        $burnFilter = ",subtitles=burn.ass"
        if ($styles.Count -gt 0) { $burnFilter += ":force_style='$($styles -join ',')'" }
        Write-Host "  track $BurnTrack of $([System.IO.Path]::GetFileName($BurnSubtitles)) ($burnCodec)"
    }

    if ($Preview) {
        $culture = [System.Globalization.CultureInfo]::InvariantCulture
        $sourceSeconds = [double]::Parse((& $Ffprobe -v error -show_entries format=duration -of csv=p=0 $Video), $culture)
        $start = if ($PreviewStart) { ConvertTo-Seconds $PreviewStart } else { $sourceSeconds * $PREVIEW_START_PART }
        $start = [math]::Max(0, [math]::Min($start, $sourceSeconds - $PREVIEW_SECONDS))
        $take = [math]::Min($PREVIEW_SECONDS, $sourceSeconds - $start)
        $startText = $start.ToString("0.###", $culture)
        Write-Step "Preview: $([math]::Round($take)) seconds from $([timespan]::FromSeconds([math]::Floor($start)).ToString()) at ${Width}x$Height"
        # the seek starts the clip at 0, so the subtitles get shifted back to the movie's clock and then back again
        $previewBurn = if ($burnFilter) { ",setpts=PTS+$startText/TB$burnFilter,setpts=PTS-STARTPTS" } else { "" }
        $previewFilter = "fps=$FPS,scale=${Width}:${Height}:force_original_aspect_ratio=decrease,pad=${Width}:${Height}:(ow-iw)/2:(oh-ih)/2,setsar=1$previewBurn,format=yuv420p"
        $clip = Join-Path $work "preview.mp4"
        Push-Location -LiteralPath $work
        try { Invoke-Ffmpeg @("-ss", $startText, "-i", $Video, "-t", $take.ToString($culture), "-an", "-sn", "-dn", "-map_chapters", "-1", "-vf", $previewFilter, "-c:v", "libx264", "-crf", "14", "-preset", "ultrafast", $clip) }
        finally { Pop-Location }

        Write-Step "Preview: bink"
        $previewDir = Join-Path ([System.IO.Path]::GetTempPath()) "JimsMoviePreview"
        New-Item -ItemType Directory -Path $previewDir -Force | Out-Null
        $previewBink = Join-Path $previewDir "$fileBase-preview.bk2"
        $radClock = [System.Diagnostics.Stopwatch]::StartNew()
        Invoke-Rad $clip $previewBink
        $radSeconds = $radClock.Elapsed.TotalSeconds
        [void](Read-BinkHeader $previewBink)

        $scale = $sourceSeconds / $take
        $jobs = if ($VideoChunkSeconds -gt 0) { [math]::Max(1, [math]::Min($BinkJobs, [math]::Ceiling($sourceSeconds / $VideoChunkSeconds))) } else { 1 }
        $previewBytes = (Get-Item -LiteralPath $previewBink).Length
        Complete-Step
        Write-Host ""
        Write-Host "Preview at ${Width}x$Height, bink quality $($BinkQuality.ToString('0.00', $culture))$(if ($Smooth) { ', smooth' })$(if ($Contrast) { ', contrast' })" -ForegroundColor Green
        Write-Host "  this minute: $(Format-Size $previewBytes)"
        Write-Host "  whole movie's video: about $(Format-Size ($previewBytes * $scale)), busy scenes make it bigger, quiet ones smaller"
        Write-Host "  bink for the whole movie: about $(Format-Duration ([timespan]::FromSeconds($radSeconds * $scale / $jobs))) with $jobs at once, plus a few minutes for the rest"
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue

        $player = Join-Path (Split-Path -Parent $Rad) "binkplay.exe"
        if (Test-Path -LiteralPath $player) {
            $zoom = [math]::Floor($PREVIEW_PLAY_HEIGHT / $Height)
            $playArguments = "`"$previewBink`""
            if ($zoom -ge 2) {
                $playArguments += " /W-$zoom /H-$zoom"
                Write-Host "  playing it at ${zoom}x so it's not tiny, the big screens stretch it too"
            }
            Write-Host "  close the player when you're done, the preview gets deleted then"
            $playing = Start-Process -FilePath $player -ArgumentList $playArguments -PassThru
            $playing.WaitForExit()
            Remove-Item -LiteralPath $previewBink -Force -ErrorAction SilentlyContinue
            if (-not (Get-ChildItem -LiteralPath $previewDir -Force)) { Remove-Item -LiteralPath $previewDir -Force -ErrorAction SilentlyContinue }
            Write-Host "  preview deleted"
        }
        else {
            Write-Host "  no binkplay.exe next to RAD, open this in RAD Video Tools to watch it:" -ForegroundColor Yellow
            Write-Host "  $previewBink"
        }
        exit 0
    }

    Write-Step "Video: ${Width}x$Height at $FPS fps"
    $silent = Join-Path $work "video.mp4"
    # subtitles go on after the pad so they're sized to the finished picture and can sit down in the black bars
    $filter = "fps=$FPS,scale=${Width}:${Height}:force_original_aspect_ratio=decrease,pad=${Width}:${Height}:(ow-iw)/2:(oh-ih)/2,setsar=1$burnFilter,format=yuv420p"
    # it's only for rad to read, so it's made as fast as it goes, not small (about 5 GB an hour at 720p).
    # ultrafast has no b-frames, and with a keyframe at every video chunk start the chunks get cut out with
    # a plain copy on exactly the right frames instead of being encoded again
    $encode = @("-c:v", "libx264", "-crf", "14", "-preset", "ultrafast")
    if ($VideoChunkSeconds -gt 0) { $encode += @("-force_key_frames", "expr:eq(mod(n,$($VideoChunkSeconds * $FPS)),0)") }
    # chapters would come along as a data track and rad goes by the longest track
    Push-Location -LiteralPath $work
    try { Invoke-Ffmpeg (@("-i", $Video, "-an", "-sn", "-dn", "-map_chapters", "-1", "-vf", $filter) + $encode + @($silent)) }
    finally { Pop-Location }

    Write-Step "Bink: compressing (this will take ages)"
    $videoDir = Split-Path -Parent $bk2
    New-Item -ItemType Directory -Path $videoDir -Force | Out-Null
    # a rerun could leave the other layout or extra video chunks lying around
    Get-ChildItem -LiteralPath $videoDir -Filter "${fileBase}_???.bk2" -ErrorAction SilentlyContinue | Remove-Item
    Get-ChildItem -LiteralPath $videoDir -Filter "$fileBase.bk2" -ErrorAction SilentlyContinue | Remove-Item

    $videoChunkCount = 0
    $videoChunkFrames = $VideoChunkSeconds * $FPS
    if ($VideoChunkSeconds -gt 0) {
        $frames = [int](& $Ffprobe -v error -count_packets -select_streams v:0 -show_entries stream=nb_read_packets -of csv=p=0 $silent)
        if ($frames -gt $videoChunkFrames) { $videoChunkCount = [int][math]::Ceiling($frames / $videoChunkFrames) }
    }

    if ($videoChunkCount -gt 0) {
        $culture = [System.Globalization.CultureInfo]::InvariantCulture
        $binkJobCount = [math]::Min($BinkJobs, $videoChunkCount)
        $radSwitches = Get-RadSwitches
        if ($binkJobCount -gt 1) { Write-Host "  $binkJobCount at a time" }
        # each RAD runs from its own runspace so several can go at once, same minimized no-focus window as Invoke-Rad
        $radScript = {
            param($rad, $source, $target, $switches)
            return (New-Object -ComObject WScript.Shell).Run("`"$rad`" bink2c `"$source`" `"$target`" $switches", 7, $true)
        }
        $pool = [runspacefactory]::CreateRunspacePool(1, $binkJobCount)
        $pool.ApartmentState = "STA"
        $pool.Open()
        $running = New-Object System.Collections.Generic.List[object]
        $nextChunk = 1
        $doneChunks = 0
        try {
            while ($doneChunks -lt $videoChunkCount) {
                # keep every slot busy, the next chunk's mp4 is only cut when a slot frees up so they don't pile up on disk
                while ($running.Count -lt $binkJobCount -and $nextChunk -le $videoChunkCount) {
                    $i = $nextChunk
                    $videoChunkStart = ($i - 1) * $videoChunkFrames
                    # runs a little long so the next video chunk can take over while this one is still showing
                    $videoChunkLength = [math]::Min($videoChunkFrames + $VIDEO_CHUNK_EXTRA_FRAMES, $frames - $videoChunkStart)
                    $videoChunkFile = Join-Path $work ("video_chunk_" + $i.ToString("000") + ".mp4")
                    # rad loses the last frame of a copied chunk that runs to the end of the file, so that one gets encoded.
                    # usually it's just the final chunk, but the one before it too when the final one's only the extra frames
                    $chunkCodec = if ($videoChunkStart + $videoChunkLength -ge $frames) { @("-c:v", "libx264", "-crf", "14", "-preset", "ultrafast") } else { @("-c", "copy") }
                    Invoke-FfmpegQuiet (@("-ss", ($videoChunkStart / $FPS).ToString($culture), "-i", $silent, "-frames:v", "$videoChunkLength", "-an", "-sn", "-dn", "-map_chapters", "-1") + $chunkCodec + @($videoChunkFile))
                    $videoChunkBink = Join-Path $videoDir ("${fileBase}_" + $i.ToString("000") + ".bk2")
                    $shell = [powershell]::Create()
                    $shell.RunspacePool = $pool
                    [void]$shell.AddScript($radScript).AddArgument($Rad).AddArgument($videoChunkFile).AddArgument($videoChunkBink).AddArgument($radSwitches)
                    $running.Add([pscustomobject]@{ Index = $i; Shell = $shell; Handle = $shell.BeginInvoke(); Source = $videoChunkFile; Target = $videoChunkBink; Length = $videoChunkLength })
                    $nextChunk++
                }
                $finished = @($running | Where-Object { $_.Handle.IsCompleted })
                if ($finished.Count -eq 0) { Start-Sleep -Milliseconds 500; continue }
                foreach ($job in $finished) {
                    [void]$running.Remove($job)
                    $result = $job.Shell.EndInvoke($job.Handle)
                    $job.Shell.Dispose()
                    Remove-Item -LiteralPath $job.Source -Force -ErrorAction SilentlyContinue
                    $exitCode = if ($result.Count -gt 0) { [int]$result[$result.Count - 1] } else { -1 }
                    if ($exitCode -ne 0 -or -not (Test-Path -LiteralPath $job.Target)) { throw "RAD Video Tools failed on video chunk $($job.Index) (exit code $exitCode)" }
                    $binkInfo = Read-BinkHeader $job.Target
                    if ($binkInfo.Frames -ne $job.Length) { throw "Video chunk $($job.Index) came out with $($binkInfo.Frames) frames, expected $($job.Length)" }
                    $doneChunks++
                    Write-Host "  video chunk $($job.Index) done, $doneChunks of $videoChunkCount"
                }
            }
        }
        finally {
            # if something failed the RADs still going are left be, stopping them would wait on them anyway.
            # their minimized windows can be closed by hand
            if ($running.Count -eq 0) {
                $pool.Close()
                $pool.Dispose()
            }
        }
    }
    else {
        Invoke-Rad $silent $bk2
        $binkInfo = Read-BinkHeader $bk2
        $frames = $binkInfo.Frames
    }
    $binkFps = $binkInfo.Fps
    $length = $frames / $binkFps
    # a tenth under the real length so it stops before bink loops back to frame 1
    $seconds = [math]::Floor(($length - 0.1) * 10) / 10
    $lengthText = $length.ToString("0.###", [System.Globalization.CultureInfo]::InvariantCulture)
    $secondsText = $seconds.ToString("0.0", [System.Globalization.CultureInfo]::InvariantCulture)
    Write-Host "  $frames frames at $binkFps fps = $lengthText seconds"

    $hasAudio = (& $Ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 $Video | Measure-Object).Count -gt 0
    $soundNames = @()
    $soundFiles = @()
    if ($hasAudio) {
        $soundDir = Split-Path -Parent $ogg
        New-Item -ItemType Directory -Path $soundDir -Force | Out-Null
        # a rerun with a different length would leave old audio chunks lying around
        Get-ChildItem -LiteralPath $soundDir -Filter "${fileBase}_???.ogg" -ErrorAction SilentlyContinue | Remove-Item
        Get-ChildItem -LiteralPath $soundDir -Filter "$fileBase.ogg" -ErrorAction SilentlyContinue | Remove-Item

        if ($SmallAudio) {
            $Mono = $true
            if ($SampleRate -le 0) { $SampleRate = 22050 }
        }
        $audioArgs = @()
        if ($AudioTrack -gt 0) { $audioArgs += @("-map", "0:a:$($AudioTrack - 1)") }
        $audioArgs += if ($Mono) { @("-ac", "1") } else { @("-ac", "2") }
        if ($SampleRate -gt 0) { $audioArgs += @("-ar", "$SampleRate") }
        if ($Normalize) {
            Write-Step "Audio: measuring the loudness"
            if (-not (Test-Path -LiteralPath $loudnessScript)) { throw "JimsLoudness.ps1 needs to be next to this script for -Normalize" }
            . $loudnessScript
            $pickedTrack = if ($AudioTrack -gt 0) { $AudioTrack - 1 } else { 0 }
            $rate = if ($SampleRate -gt 0) { $SampleRate } else { [int](& $Ffprobe -v error -select_streams "a:$pickedTrack" -show_entries stream=sample_rate -of csv=p=0 $Video) }
            $measureInput = @("-i", $Video)
            if ($AudioTrack -gt 0) { $measureInput += @("-map", "0:a:$($AudioTrack - 1)") }
            $loudness = Get-LoudnessFilter $Ffmpeg $measureInput $(if ($Mono) { 1 } else { 2 }) $rate
            if ($loudness) { $audioArgs += @("-af", $loudness) }
            if ($AudioGain -ne 0) { Write-Host "  The $AudioGain dB boost is left out, the loudness takes care of it" }
        }
        elseif ($AudioGain -ne 0) { $audioArgs += @("-af", "volume=$($AudioGain.ToString([System.Globalization.CultureInfo]::InvariantCulture))dB") }
        $encode = @("-c:a", "libvorbis", "-q:a", "$AudioQuality")

        if ($AudioChunkSeconds -gt 0) {
            Write-Step "Audio: ogg in $AudioChunkSeconds second audio chunks"
            $audioChunkText = $AudioChunkSeconds.ToString([System.Globalization.CultureInfo]::InvariantCulture)
            $culture = [System.Globalization.CultureInfo]::InvariantCulture
            $overlapText = $AudioChunkOverlap.ToString($culture)
            # cut from a wav, seeking the mp4 for every audio chunk is painfully slow
            $wav = Join-Path $work "audio.wav"
            Invoke-Ffmpeg (@("-i", $Video, "-vn") + $audioArgs + @("-c:a", "pcm_s16le", $wav))
            $audioSeconds = [double]::Parse((& $Ffprobe -v error -show_entries format=duration -of csv=p=0 $wav), $culture)
            $count = [int][math]::Ceiling($audioSeconds / $AudioChunkSeconds)
            $takeText = ($AudioChunkSeconds + $AudioChunkOverlap).ToString($culture)
            # one ffmpeg per audio chunk, the segment muxer can't overlap them. they all run side by side
            $chunkRuns = @()
            for ($i = 1; $i -le $count; $i++) {
                $number = $i.ToString("000")
                $file = "${fileBase}_$number.ogg"
                $startText = (($i - 1) * $AudioChunkSeconds).ToString($culture)
                $chunkRuns += , (@("-ss", $startText, "-t", $takeText, "-i", $wav) + $encode + @((Join-Path $soundDir $file)))
                $soundNames += "${movieId}_$number"
                $soundFiles += $file
            }
            Invoke-FfmpegMany $chunkRuns
        }
        else {
            Write-Step "Audio: ogg"
            Invoke-Ffmpeg (@("-i", $Video, "-vn") + $audioArgs + $encode + @($ogg))
            $soundNames += $movieId
            $soundFiles += "$fileBase.ogg"
        }

        # what it'll cost in game: every audio chunk ends up decoded to 16 bit and cached
        $first = Join-Path $soundDir $soundFiles[0]
        $parts = ((& $Ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate,channels -of csv=p=0 $first) -join ",") -split ","
        $memoryMb = [double]$parts[0] * [double]$parts[1] * 2 * $length / 1MB
        Write-Host ("  {0} Hz, {1} channel(s), about {2:N0} MB of memory once the game's played it all" -f $parts[0], $parts[1], $memoryMb)
    }
    else {
        Write-Host "  no audio in the source, the movie will be silent" -ForegroundColor Yellow
    }

    Write-Step "Colors: $ColorFps a second"
    $colorSlices = 4
    # one txt per video chunk so the mod only reads the bit that's playing
    $colorChunkSeconds = if ($VideoChunkSeconds -gt 0) { $VideoChunkSeconds } else { 60 }
    $oldColors = Join-Path $luaDir "${fileStem}_Colors.lua"
    # an add-on made the old way keeps the file so workshop updates don't trip, but the whole movie table would win
    # over the txt files so it gets emptied out
    if (Test-Path -LiteralPath $oldColors) {
        Write-TextFile $oldColors "-- colors moved to media/colors, this is just a placeholder so updates don't break"
        Write-Host "  emptied the old $([System.IO.Path]::GetFileName($oldColors)), the colors are txt files now"
    }
    # read from the small 30fps video rad got instead of decoding the full size source again. the picture
    # inside the black bars is worked out the same way the scale did it, less a pixel each side to be safe
    $sourceWidth, $sourceHeight = @((& $Ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x $Video) -split 'x' | ForEach-Object { [double]$_ })
    $fit = [math]::Min($Width / $sourceWidth, $Height / $sourceHeight)
    $cropWidth = [math]::Max(2, [math]::Min($Width, [math]::Floor($sourceWidth * $fit) - 2))
    $cropHeight = [math]::Max(2, [math]::Min($Height, [math]::Floor($sourceHeight * $fit) - 2))
    $colorCount = @(& (Join-Path $PSScriptRoot "Make-MovieColors.ps1") -Video $silent -OutDir (Join-Path $mediaDir "colors") -Prefix "${fileBase}_" `
        -ChunkSeconds $colorChunkSeconds -Fps $ColorFps -Slices $colorSlices -Ffmpeg $Ffmpeg -Crop "${cropWidth}:$cropHeight")[-1]

    Write-Step "Mod files"
    if (-not $Trailer) {
    Write-TextFile (Join-Path $modDir "42\mod.info") @"
name=Jim's Movie Theater: $Name
id=$modId
description=Movie add-on for Jim's Movie Theater.
require=JimsMovies
poster=poster.png
icon=jbm-addon-icon.png
"@
    Copy-Item (Join-Path $PSScriptRoot "jbm-addon-icon.png") (Join-Path $modDir "42\jbm-addon-icon.png") -Force
    # keep whatever pictures are there, somebody might've made their own
    $previewPicture = Join-Path $PSScriptRoot "jbm-addon-preview.png"
    $posterPicture = Join-Path $modDir "42\poster.png"
    if (-not (Test-Path -LiteralPath $posterPicture)) { Copy-Item $previewPicture $posterPicture }
    if ($isWorkshopItem) {
        $previewTarget = Join-Path $itemDir "preview.png"
        if (-not (Test-Path -LiteralPath $previewTarget)) { Copy-Item $previewPicture $previewTarget }
        $descriptionLines = @(
            "description=[h1]$Name[/h1]",
            "description=A movie add-on for [url=https://steamcommunity.com/sharedfiles/filedetails/?id=$THEATER_WORKSHOP_ID][u]Jim's Movie Theater[/u][/url]",
            "description=",
            "description=[hr][/hr]"
        )
        $text = "$Description".Trim()
        if ($text) { $descriptionLines += @($text -split '\r?\n' | ForEach-Object { "description=$($_.TrimEnd())" }) }
        $descriptionLines += @("description=", "description=[hr][/hr]")
        # never write over the rest of it, the game puts the workshop id in there on the first upload
        $workshopTxt = Join-Path $itemDir "workshop.txt"
        $workshopLines = $null
        if (-not (Test-Path -LiteralPath $workshopTxt)) {
            $workshopLines = @("version=1", "title=$Name Add-on Movie") + $descriptionLines + @("tags=Build 42", "visibility=public")
        }
        elseif ($newDescription) {
            $workshopLines = @()
            $placed = $false
            foreach ($line in [System.IO.File]::ReadAllLines($workshopTxt)) {
                if ($line -notlike "description=*") { $workshopLines += $line }
                elseif (-not $placed) { $workshopLines += $descriptionLines; $placed = $true }
            }
            if (-not $placed) { $workshopLines += $descriptionLines }
            Write-Host "  redid the description in workshop.txt"
        }
        if ($workshopLines) {
            [System.IO.File]::WriteAllText($workshopTxt, ($workshopLines -join "`r`n") + "`r`n", (New-Object System.Text.UTF8Encoding $false))
        }
    }
    }

    $videoLines = "video = `"$fileBase.bk2`","
    if ($videoChunkCount -gt 0) {
        $videoLines = "videoPrefix = `"${fileBase}_`",`n    videoCount = $videoChunkCount,`n    videoChunkSeconds = $VideoChunkSeconds,"
    }

    $soundLine = ""
    if ($soundNames.Count -gt 1) {
        $soundLine = "`n    soundPrefix = `"${movieId}_`",`n    soundCount = $($soundNames.Count),`n    audioChunkSeconds = $audioChunkText,`n    audioChunkOverlap = $overlapText,"
    }
    elseif ($soundNames.Count -eq 1) {
        $soundLine = "`n    sound = `"$($soundNames[0])`","
    }
    $colorFpsText = $ColorFps.ToString([System.Globalization.CultureInfo]::InvariantCulture)
    $colorLines = "`n    colorPrefix = `"media/colors/${fileBase}_`",`n    colorMod = `"$modId`",`n    colorCount = $colorCount," +
        "`n    colorChunkSeconds = $colorChunkSeconds,`n    colorFps = $colorFpsText,`n    colorSlices = $colorSlices,"
    $genreLine = if ($Genre) { "`n    genre = `"$Genre`"," } else { "" }
    $registerCall = if ($Trailer) { "registerTrailer(`"$featureId`"" } else { "registerMovie(`"$movieId`"" }
    $nameLine = if ($Trailer) { "" } else { "`n    name = `"IGUI_JimsMovies${Id}_Name`",$genreLine$posterLine" }
    Write-TextFile (Join-Path $luaDir "$fileStem.lua") @"
require "JimsMovies/JimsMoviesAPI"

-- $frames frames @ $binkFps = $lengthText seconds
JimsMovies.$registerCall, {
    $videoLines
    width = $Width,
    height = $Height,
    seconds = $secondsText,$soundLine$colorLines$nameLine
})
"@

    if ($hasAudio) {
        $entries = for ($i = 0; $i -lt $soundNames.Count; $i++) {
            @"
    sound $($soundNames[$i])
    {
        category = World,
        is3D = false,
        clip
        {
            file = media/sound/$($soundFiles[$i]),
            distanceMax = 0,
            volume = 1.0,
        }
    }
"@
        }
        Write-TextFile (Join-Path $mediaDir "scripts\${fileStem}Sounds.txt") ("module Base`n{`n" + ($entries -join "`n") + "`n}")
    }

    if (-not $Trailer) {
    $jsonName = $Name.Replace('\', '\\').Replace('"', '\"')
    Write-TextFile (Join-Path $mediaDir "lua\shared\Translate\EN\IG_UI.json") @"
{
    "IGUI_JimsMovies${Id}_Name": "$jsonName"
}
"@
    }

}
finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

if ($trailerVideo) {
    $trailerSettings = @{
        Video = $trailerVideo
        Trailer = $true
        PartOfMovie = $true
        Id = $Id
        OutDir = $OutDir
        Mono = [bool]$Mono
        SmallAudio = [bool]$SmallAudio
        SampleRate = $SampleRate
        AudioGain = $TrailerAudioGain
        Normalize = [bool]$Normalize
        AudioChunkSeconds = $AudioChunkSeconds
        AudioChunkOverlap = $AudioChunkOverlap
        VideoChunkSeconds = $VideoChunkSeconds
        BinkJobs = $BinkJobs
        BinkQuality = $BinkQuality
        Smooth = [bool]$Smooth
        Contrast = [bool]$Contrast
        Width = $Width
        Height = $Height
        ColorFps = $ColorFps
        AudioQuality = $AudioQuality
        Rad = $Rad
        Ffmpeg = $Ffmpeg
        Ffprobe = $Ffprobe
    }
    # the trailer run times its own steps too, this is all of it
    Write-Step "Trailer"
    & $PSCommandPath @trailerSettings
}

if (($ExtraAudioTrack -gt 0 -or $AllAudio -or $AudioTracks) -and -not $Trailer) {
    Write-Step "Other audio tracks"
    $audioSettings = @{
        Source = $Video
        Id = $Id
        OutDir = $OutDir
        AudioGain = $AudioGain
        Normalize = [bool]$Normalize
        AudioQuality = $AudioQuality
        Ffmpeg = $Ffmpeg
        Ffprobe = $Ffprobe
        Replace = $true
    }
    if ($AudioTracks) {
        $audioSettings.Tracks = $AudioTracks
        if ($AudioTrack -gt 0) { $audioSettings.SkipTrack = $AudioTrack }
    }
    elseif ($AllAudio) {
        $audioSettings.AllTracks = $true
        if ($AudioTrack -gt 0) { $audioSettings.SkipTrack = $AudioTrack }
    }
    else {
        $audioSettings.Track = $ExtraAudioTrack
        if ($ExtraAudioLanguage) { $audioSettings.Language = $ExtraAudioLanguage }
    }
    # a bad track shouldn't make it look like the whole movie failed
    try { & $audioScript @audioSettings }
    catch {
        Write-Host "  Other audio tracks didn't work: $($_.Exception.Message)" -ForegroundColor Yellow
        Write-Host "  The movie's fine, you can add them later with Make-JimsAudio.ps1" -ForegroundColor Yellow
    }
}

if (($Captions -or $CaptionPicks) -and -not $Trailer) {
    Write-Step "Caption tracks"
    $captionSettings = @{
        Id = $Id
        OutDir = $OutDir
        Ffmpeg = $Ffmpeg
        Ffprobe = $Ffprobe
        Rad = $Rad
        Replace = $true
    }
    if ($CaptionPicks) { $captionSettings.Picks = $CaptionPicks }
    elseif ($AllCaptions) { $captionSettings.Subtitles = $Captions; $captionSettings.AllTracks = $true }
    else {
        $captionSettings.Subtitles = $Captions
        $captionSettings.Track = $CaptionTrack
        if ($CaptionLanguage) { $captionSettings.Language = $CaptionLanguage }
    }
    if ($BurnFont) { $captionSettings.Font = $BurnFont }
    # bad subtitles shouldn't make it look like the whole movie failed
    try { & $captionsScript @captionSettings }
    catch {
        Write-Host "  Captions didn't work: $($_.Exception.Message)" -ForegroundColor Yellow
        Write-Host "  The movie's fine, you can add captions later with Make-JimsCaptions.ps1" -ForegroundColor Yellow
    }
}

# the movie's run lists the trailer's time as one step, so a trailer made with it only closes its last step
if ($PartOfMovie) { Complete-Step }
else { Write-Times }

if ($Trailer -and -not $PartOfMovie) {
    Write-Host ""
    Write-Host "Added the trailer to $itemDir" -ForegroundColor Green
}
elseif (-not $PartOfMovie) {
    Write-Host ""
    Write-Host "Made $itemDir" -ForegroundColor Green
    # an add-on that was already there keeps its layout, so go by what got made
    $belongsIn = Join-Path $env:USERPROFILE "Zomboid\$(if ($isWorkshopItem) { 'Workshop' } else { 'mods' })"
    $inPlace = [System.IO.Path]::GetFullPath($OutDir).TrimEnd('\') -eq $belongsIn
    if ($isWorkshopItem -and -not $inPlace) {
        Write-Host "Move that folder into $belongsIn and it's ready to upload from the game's Workshop menu." -ForegroundColor Green
    }
    elseif ($isWorkshopItem) { Write-Host "It's ready to upload from the game's Workshop menu." -ForegroundColor Green }
    elseif (-not $inPlace) { Write-Host "Move that folder into $belongsIn to play it." -ForegroundColor Green }
    Write-Host "Enable $modId next to Jim's Movie Theater and it'll be in the Start Movie list." -ForegroundColor Green
}
