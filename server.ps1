$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:3000/')
$listener.Prefixes.Add('http://127.0.0.1:3000/')

try {
    $listener.Start()
} catch {
    Write-Error 'Failed to start listener on port 3000. Port might be in use or requires higher permissions.'
    exit 1
}

Write-Host ''
Write-Host '======================================================'
Write-Host '🚀 Native PowerShell Portfolio Server started!'
Write-Host '🔗 Local Address: http://localhost:3000'
Write-Host '🔗 Local IP Address: http://127.0.0.1:3000'
Write-Host 'Press Ctrl+C in terminal to stop the server.'
Write-Host '======================================================'
Write-Host ''

# Helper to get mime type
function Get-MimeType($filePath) {
    $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
    switch ($ext) {
        '.html' { return 'text/html; charset=utf-8' }
        '.css'  { return 'text/css' }
        '.js'   { return 'application/javascript; charset=utf-8' }
        '.json' { return 'application/json; charset=utf-8' }
        '.png'  { return 'image/png' }
        '.jpg'  { return 'image/jpeg' }
        '.jpeg' { return 'image/jpeg' }
        '.gif'  { return 'image/gif' }
        '.svg'  { return 'image/svg+xml' }
        '.ico'  { return 'image/x-icon' }
        default { return 'application/octet-stream' }
    }
}

$currentDir = Get-Location

while ($listener.IsListening) {
    try {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        # Decode using native System.Uri method (always available)
        $decodedUrl = [uri]::UnescapeDataString($request.Url.LocalPath)
        Write-Host "Request: $($request.HttpMethod) $decodedUrl"
        
        if ($decodedUrl -eq '/' -or $decodedUrl -eq '/index.html') {
            $decodedUrl = '/Ayesha Irfan Portfolio.html'
        }
        
        $filePath = Join-Path $currentDir $decodedUrl.TrimStart('/')
        
        if (Test-Path $filePath -PathType Leaf) {
            $mime = Get-MimeType $filePath
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            
            $response.StatusCode = 200
            $response.ContentType = $mime
            $response.ContentLength64 = $bytes.Length
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
            Write-Host "Response: 200 OK ($mime) -> $decodedUrl"
        } else {
            # Fallback to main file for routing
            $mainFile = Join-Path $currentDir 'Ayesha Irfan Portfolio.html'
            if (Test-Path $mainFile -PathType Leaf) {
                $bytes = [System.IO.File]::ReadAllBytes($mainFile)
                $response.StatusCode = 200
                $response.ContentType = 'text/html; charset=utf-8'
                $response.ContentLength64 = $bytes.Length
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
                Write-Host "Response: 200 OK (Fallback HTML) -> $decodedUrl"
            } else {
                $response.StatusCode = 404
                $response.ContentType = 'text/plain'
                $bytes = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
                Write-Host "Response: 404 Not Found -> $decodedUrl"
            }
        }
        $response.Close()
    } catch {
        # Connection could have aborted, just continue listening
        Write-Host "Error processing request: $_"
        if ($null -ne $response) {
            try { $response.Close() } catch {}
        }
    }
}
