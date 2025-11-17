
$watcher = New-Object IO.FileSystemWatcher "C:\Video\MOVIES"
$watcher.EnableRaisingEvents = $true
$watcher.IncludeSubdirectories = $true

Register-ObjectEvent $watcher Created -Action {
    function To-TitleCase {
        param ([string]$str)
        $textInfo = [System.Globalization.CultureInfo]::CurrentCulture.TextInfo
        return $textInfo.ToTitleCase($str.ToLower())
    }

    $recievedFolderPath = $Event.SourceEventArgs.FullPath
    $recievedFolderName = $Event.SourceEventArgs.Name
    $cleanFolderName = ""


    try{
        Add-Content -Path "C:\Video\log.txt" -Value "Received folder: $recievedFolderName, cleaning to: $cleanFolderName"
        # Convert folder name to Title Case for Plex friendliness
        $cleanFolderName = To-TitleCase $recievedFolderName

        # Define output folder using clean name
        $outputFolderPath = Join-Path "C:\Video\CompressedMovies" $cleanFolderName

        Add-Content -Path "C:\Video\log.txt" -Value "Received folder: $recievedFolderName, cleaned to: $cleanFolderName"

        # Create output folder if it doesn't exist
        if (-not (Test-Path $outputFolderPath)) {
            New-Item -ItemType Directory -Path $outputFolderPath | Out-Null
        }
    }
    catch{
        Add-Content -Path "C:\Video\log.txt" -Value "Error processing: $_"
    }

    Start-Sleep -Seconds 5
    
    try {
        # Process all files in received folder
        Get-ChildItem $recievedFolderPath -File -Recurse | ForEach-Object {
            $input = $_.FullName
            # Define output file name exactly as the folder name + ".mp4"
            $output = Join-Path $outputFolderPath ($cleanFolderName + ".mp4")

            Add-Content -Path "C:\Video\log.txt" -Value "Processing File: $input"
            HandBrakeCLI --input $input --output $output --encoder nvenc_h264 --all-subtitles --subtitle-default=1
            Add-Content -Path "C:\Video\log.txt" -Value "Done Processing $output"
        }

        # After processing, send the entire cleaned folder to Plex server
        $landingFolder = "/home/sn21/media/movies"
        scp -r $outputFolderPath sn21@Plex:$landingFolder

        Add-Content -Path "C:\Video\log.txt" -Value "Uploaded $cleanFolderName to Plex."
    }
    catch {
        Add-Content -Path "C:\Video\log.txt" -Value "Error processing: $_"
    }
}
