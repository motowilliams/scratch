function New-AsciiTable {
    <#
    .SYNOPSIS
    Generates a formatted ASCII table from input data.
    
    .DESCRIPTION
    Creates a nicely formatted ASCII table with borders and proper column alignment.
    Supports custom headers, various border styles, and automatic column width calculation.
    
    .PARAMETER Data
    Array of objects or hashtables to display in the table.
    
    .PARAMETER Headers
    Custom column headers. If not provided, uses property names from first object.
    
    .PARAMETER BorderStyle
    Style of table borders: Single, Double, Heavy, or None.
    
    .PARAMETER Alignment
    Column alignment: Left, Right, or Center. Can be array for per-column alignment.
    
    .PARAMETER MinWidth
    Minimum width for columns (default: 3).
    
    .PARAMETER MaxWidth
    Maximum width for columns (default: 50).
    
    .EXAMPLE
    $data = @(
        @{Name="John"; Age=25; City="New York"}
        @{Name="Jane"; Age=30; City="Los Angeles"}
        @{Name="Bob"; Age=22; City="Chicago"}
    )
    New-AsciiTable -Data $data
    
    .EXAMPLE
    Get-Process | Select-Object Name, Id, CPU -First 5 | New-AsciiTable -BorderStyle Double
    #>
    
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object[]]$Data,
        
        [string[]]$Headers,
        
        [ValidateSet("Single", "Double", "Heavy", "None")]
        [string]$BorderStyle = "Single",
        
        [ValidateSet("Left", "Right", "Center")]
        [string[]]$Alignment = "Left",
        
        [int]$MinWidth = 3,
        
        [int]$MaxWidth = 50
    )
    
    begin {
        $InputData = @()
    }
    
    process {
        $InputData += $Data
    }
    
    end {
        if ($InputData.Count -eq 0) {
            Write-Warning "No data provided to generate table."
            return
        }
        
        # Get border characters based on style
        $BorderChars = switch ($BorderStyle) {
            "Single" { @{
                TopLeft = "┌"; TopRight = "┐"; BottomLeft = "└"; BottomRight = "┘"
                Horizontal = "─"; Vertical = "│"; Cross = "┼"
                TopTee = "┬"; BottomTee = "┴"; LeftTee = "├"; RightTee = "┤"
            }}
            "Double" { @{
                TopLeft = "╔"; TopRight = "╗"; BottomLeft = "╚"; BottomRight = "╝"
                Horizontal = "═"; Vertical = "║"; Cross = "╬"
                TopTee = "╦"; BottomTee = "╩"; LeftTee = "╠"; RightTee = "╣"
            }}
            "Heavy" { @{
                TopLeft = "┏"; TopRight = "┓"; BottomLeft = "┗"; BottomRight = "┛"
                Horizontal = "━"; Vertical = "┃"; Cross = "╋"
                TopTee = "┳"; BottomTee = "┻"; LeftTee = "┣"; RightTee = "┫"
            }}
            "None" { @{
                TopLeft = " "; TopRight = " "; BottomLeft = " "; BottomRight = " "
                Horizontal = " "; Vertical = " "; Cross = " "
                TopTee = " "; BottomTee = " "; LeftTee = " "; RightTee = " "
            }}
        }
        
        # Convert input data to consistent format
        $TableData = @()
        foreach ($item in $InputData) {
            if ($item -is [hashtable]) {
                $TableData += [PSCustomObject]$item
            } else {
                $TableData += $item
            }
        }
        
        # Get column names
        $Columns = if ($Headers) {
            $Headers
        } else {
            ($TableData[0] | Get-Member -MemberType Properties).Name
        }
        
        # Calculate column widths
        $ColumnWidths = @{}
        foreach ($col in $Columns) {
            $maxWidth = [Math]::Max($col.Length, $MinWidth)
            foreach ($row in $TableData) {
                $value = if ($row.$col -ne $null) { $row.$col.ToString() } else { "" }
                $maxWidth = [Math]::Max($maxWidth, $value.Length)
            }
            $ColumnWidths[$col] = [Math]::Min($maxWidth, $MaxWidth)
        }
        
        # Ensure alignment array matches column count
        if ($Alignment.Count -eq 1) {
            $Alignment = $Alignment * $Columns.Count
        } elseif ($Alignment.Count -lt $Columns.Count) {
            $Alignment += ("Left" * ($Columns.Count - $Alignment.Count))
        }
        
        # Helper function to align text
        function Format-Cell {
            param($Text, $Width, $Align)
            
            $text = if ($Text -ne $null) { $Text.ToString() } else { "" }
            if ($text.Length -gt $Width) {
                $text = $text.Substring(0, $Width - 3) + "..."
            }
            
            switch ($Align) {
                "Right" { $text.PadLeft($Width) }
                "Center" { 
                    $padding = $Width - $text.Length
                    $leftPad = [Math]::Floor($padding / 2)
                    $rightPad = $padding - $leftPad
                    (" " * $leftPad) + $text + (" " * $rightPad)
                }
                default { $text.PadRight($Width) }
            }
        }
        
        # Build table
        $result = @()
        
        # Top border
        if ($BorderStyle -ne "None") {
            $topBorder = $BorderChars.TopLeft
            for ($i = 0; $i -lt $Columns.Count; $i++) {
                $topBorder += $BorderChars.Horizontal * ($ColumnWidths[$Columns[$i]] + 2)
                if ($i -lt $Columns.Count - 1) {
                    $topBorder += $BorderChars.TopTee
                }
            }
            $topBorder += $BorderChars.TopRight
            $result += $topBorder
        }
        
        # Header row
        $headerRow = $BorderChars.Vertical
        for ($i = 0; $i -lt $Columns.Count; $i++) {
            $headerRow += " " + (Format-Cell $Columns[$i] $ColumnWidths[$Columns[$i]] $Alignment[$i]) + " "
            if ($i -lt $Columns.Count - 1) {
                $headerRow += $BorderChars.Vertical
            }
        }
        $headerRow += $BorderChars.Vertical
        $result += $headerRow
        
        # Header separator
        if ($BorderStyle -ne "None") {
            $separator = $BorderChars.LeftTee
            for ($i = 0; $i -lt $Columns.Count; $i++) {
                $separator += $BorderChars.Horizontal * ($ColumnWidths[$Columns[$i]] + 2)
                if ($i -lt $Columns.Count - 1) {
                    $separator += $BorderChars.Cross
                }
            }
            $separator += $BorderChars.RightTee
            $result += $separator
        }
        
        # Data rows
        foreach ($row in $TableData) {
            $dataRow = $BorderChars.Vertical
            for ($i = 0; $i -lt $Columns.Count; $i++) {
                $dataRow += " " + (Format-Cell $row.($Columns[$i]) $ColumnWidths[$Columns[$i]] $Alignment[$i]) + " "
                if ($i -lt $Columns.Count - 1) {
                    $dataRow += $BorderChars.Vertical
                }
            }
            $dataRow += $BorderChars.Vertical
            $result += $dataRow
        }
        
        # Bottom border
        if ($BorderStyle -ne "None") {
            $bottomBorder = $BorderChars.BottomLeft
            for ($i = 0; $i -lt $Columns.Count; $i++) {
                $bottomBorder += $BorderChars.Horizontal * ($ColumnWidths[$Columns[$i]] + 2)
                if ($i -lt $Columns.Count - 1) {
                    $bottomBorder += $BorderChars.BottomTee
                }
            }
            $bottomBorder += $BorderChars.BottomRight
            $result += $bottomBorder
        }
        
        # Output the table
        $result -join "`n"
    }
}

# Example usage and demonstration
Write-Host "ASCII Table Generator Examples" -ForegroundColor Cyan
Write-Host "===============================" -ForegroundColor Cyan

# Example 1: Basic table with hashtable data
Write-Host "`nExample 1: Basic table" -ForegroundColor Yellow
$sampleData = @(
    @{Name="Alice Johnson"; Age=28; Department="Engineering"; Salary=75000}
    @{Name="Bob Smith"; Age=35; Department="Marketing"; Salary=65000}
    @{Name="Carol Davis"; Age=42; Department="Sales"; Salary=80000}
    @{Name="David Wilson"; Age=29; Department="Engineering"; Salary=72000}
)

New-AsciiTable -Data $sampleData

# Example 2: Different border styles
Write-Host "`n`nExample 2: Double border style" -ForegroundColor Yellow
$sampleData | New-AsciiTable -BorderStyle Double

# Example 3: Custom headers and alignment
Write-Host "`n`nExample 3: Custom headers and alignment" -ForegroundColor Yellow
$sampleData | New-AsciiTable -Headers @("Full Name", "Years", "Dept", "Annual Pay") -Alignment @("Left", "Right", "Center", "Right") -BorderStyle Heavy

# Example 4: No borders
Write-Host "`n`nExample 4: No borders" -ForegroundColor Yellow
$sampleData | Select-Object Name, Age, Department | New-AsciiTable -BorderStyle None

Write-Host "`n`nTo use with pipeline data, try:" -ForegroundColor Green
Write-Host "Get-Process | Select-Object Name, Id, CPU -First 5 | New-AsciiTable" -ForegroundColor Gray
