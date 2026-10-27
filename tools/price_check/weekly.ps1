# Weekly shelf-price run for Windows. Saves every page in live\shops.local.json,
# adds the new prices to observations.csv and writes the price proposal to
# reports\proposal-<date>.txt. It never changes a price in the app: after
# reading the report, apply with
#     py tools\price_check\propose_prices.py --min-shops 2 --apply
#
# Run it by hand:   powershell -ExecutionPolicy Bypass -File tools\price_check\weekly.ps1
# or register it (Mondays 09:00, only while you are logged in, because the
# browser window is visible and a "verify you are human" page needs you):
#     schtasks /Create /SC WEEKLY /D MON /ST 09:00 /TN "Molokheya prices" /TR "powershell -ExecutionPolicy Bypass -File C:\full\path\to\tools\price_check\weekly.ps1"
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

if (Get-Command py -ErrorAction SilentlyContinue) { $python = "py" }
elseif (Get-Command python -ErrorAction SilentlyContinue) { $python = "python" }
else { throw "Python was not found. Install it from python.org, then run this again." }

Write-Host "1/3 Saving the shop pages (solve any human check in the browser window)..."
Push-Location (Join-Path $here "live")
try { node scrape.js } finally { Pop-Location }

Write-Host "2/3 Adding the new prices to observations.csv..."
& $python (Join-Path $here "refresh.py") --apply

Write-Host "3/3 Writing the proposal..."
$reports = Join-Path $here "reports"
New-Item -ItemType Directory -Force -Path $reports | Out-Null
$report = Join-Path $reports ("proposal-" + (Get-Date -Format "yyyy-MM-dd") + ".txt")
& $python (Join-Path $here "propose_prices.py") --min-shops 2 | Tee-Object -FilePath $report

Write-Host ""
Write-Host "Report saved to $report"
Write-Host "Look at every BIG MOVE and WIDE SPREAD line before applying."
