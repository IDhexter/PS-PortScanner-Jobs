# --- CONFIGURAÇÃO MANUAL ---
$Rede = "10.174.25"
$Porta = 22
# ---------------------------

$Arquivo = "$env:USERPROFILE\Desktop\inventario_runspaces_porta$Porta.csv"
Write-Host "Iniciando varredura ultra-rápida (Runspaces) na rede $Rede.1-254 na porta $Porta..." -ForegroundColor Cyan

$RunspacePool = [runspacefactory]::CreateRunspacePool(1, 30)
$RunspacePool.Open()
$Jobs = @()

$ScriptBlock = {
    param($IP, $Porta)
    $TcpClient = New-Object System.Net.Sockets.TcpClient
    $Connect = $TcpClient.BeginConnect($IP, $Porta, $null, $null)
    $Wait = $Connect.AsyncWaitHandle.WaitOne(1000, $false)

    if ($Wait -and $TcpClient.Connected) {
        $TcpClient.EndConnect($Connect)
        $TcpClient.Close()
        return [PSCustomObject]@{ IP = $IP; Porta = $Porta; Status = "Aberta" }
    }
    $TcpClient.Close()
    return $null
}

foreach ($i in 1..254) {
    $IP = "$Rede.$i"
    $PowerShell = [powershell]::Create().AddScript($ScriptBlock).AddArgument($IP).AddArgument($Porta)
    $PowerShell.RunspacePool = $RunspacePool
    $Jobs += [PSCustomObject]@{ Pipe = $PowerShell; Result = $PowerShell.BeginInvoke() }
}

Write-Host "Aguardando respostas dos ativos..." -ForegroundColor DarkGray
$Resultado = @()
foreach ($Job in $Jobs) {
    $SubResult = $Job.Pipe.EndInvoke($Job.Result)
    if ($SubResult) {
        Write-Host "[+] $($SubResult.IP): Porta $Porta ABERTA" -ForegroundColor Green
        $Resultado += $SubResult
    }
    $Job.Pipe.Dispose()
}

$RunspacePool.Close()
$RunspacePool.Dispose()

if ($Resultado) {
    $Resultado | Export-Csv -Path $Arquivo -NoTypeInformation -Encoding UTF8
    Write-Host "`nInventário gerado em: $Arquivo" -ForegroundColor Yellow
} else {
    Write-Host "`nNenhum ativo encontrado." -ForegroundColor Red
}