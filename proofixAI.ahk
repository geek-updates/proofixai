/*
ProofixAI

Author: Arshit Vaghasiya | Geek Updates
Date: 13-August-2025
More tech tips and tricks: https://geek-updates.com/
For the tutorial and more details, visit: http://bit.ly/proofixai

WHAT IT DOES:
- Select text, press Alt+P: Fix grammar/spelling instantly
- Alt+L: View edit history
 
CREDITS:
cJson.ahk - The first and only AutoHotkey JSON library to use embedded compiled C for high performance
Author: G33kDude
Source: https://github.com/G33kDude/cJson.ahk

Gemini API integration code by u/Laser_Made
Author: https://www.reddit.com/user/Laser_Made/
Source: https://www.reddit.com/r/AutoHotkey/comments/1ci2x6q/comment/l2hrijw/
*/

#Requires AutoHotkey v2.0+
#SingleInstance Force
#include JSON.ahk

; Global variables
logFile := A_AppData . "\ProofixAI_log.txt"
filePath := ".\geminiAPI.txt"
geminiAPIkey := FileRead(filePath, "UTF-8")

; Initialize log file with UTF-8 encoding
InitializeLog() {
    if (!FileExist(logFile)) {
        FileAppend("=== Text Proofreading Log ===`n", logFile, "UTF-8")
        FileAppend("Started: " . FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss") . "`n`n", logFile, "UTF-8")
    }
}

; Simple proofreading function
ProofreadText(inputText, apikey) {
    prompt := "Proofread the following text for grammar, spelling, and punctuation errors. Provide only the corrected text. Do not include any introductory or concluding remarks. Text: `"" . inputText . "`""
    strUrl := "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?key=" apikey
    
    ; Show thinking status at mouse position
    MouseGetPos(&mouseX, &mouseY)
    ToolTip("Thinking...", mouseX + 10, mouseY + 10)
    
    ; Log input
    LogSession(inputText, "")
    
    api := ComObject("MSXML2.XMLHTTP")
    
    try {
        api.Open("POST", strUrl, false)
        api.SetRequestHeader("Content-Type", "application/json")
        api.Send(JSON.Dump({contents:[{parts:[{text:prompt}]}]}))
        
        while (api.readyState != 4) {
            Sleep(100)
        }
        
        if (api.status != 200) {
            MouseGetPos(&mouseX, &mouseY)
            ToolTip("❌ Error occurred", mouseX + 10, mouseY + 10)
            SetTimer(() => ToolTip(), -2000)
            return ""
        }
        
        ; Process response and replace text
        response := api.responseText
        correctedText := ProcessAndReplace(response, inputText)
        
        ; Log output
        LogSession(inputText, correctedText)
        
        ; Show completion status
        MouseGetPos(&mouseX, &mouseY)
        if (correctedText != inputText) {
            ToolTip("Text corrected", mouseX + 10, mouseY + 10)
        } else {
            ToolTip("No changes needed", mouseX + 10, mouseY + 10)
        }
        SetTimer(() => ToolTip(), -1500)
        
        return correctedText
        
    } catch Error as e {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ Connection failed", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -2000)
        return ""
    }
}

; Custom prompt processing function
ProcessWithCustomPrompt(inputText, userPrompt, apikey) {
    ; Append the required text to user's prompt
    fullPrompt := userPrompt . " Do not include any introductory or concluding remarks. Text: `"" . inputText . "`""
    strUrl := "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?key=" apikey
    
    ; Show thinking status at mouse position
    MouseGetPos(&mouseX, &mouseY)
    ToolTip("Processing with custom prompt...", mouseX + 10, mouseY + 10)
    
    ; Log input with custom prompt notation
    LogSessionWithPrompt(inputText, "", userPrompt)
    
    api := ComObject("MSXML2.XMLHTTP")
    
    try {
        api.Open("POST", strUrl, false)
        api.SetRequestHeader("Content-Type", "application/json")
        api.Send(JSON.Dump({contents:[{parts:[{text:fullPrompt}]}]}))
        
        while (api.readyState != 4) {
            Sleep(100)
        }
        
        if (api.status != 200) {
            MouseGetPos(&mouseX, &mouseY)
            ToolTip("❌ Error occurred", mouseX + 10, mouseY + 10)
            SetTimer(() => ToolTip(), -2000)
            return ""
        }
        
        ; Process response and replace text
        response := api.responseText
        processedText := ProcessAndReplace(response, inputText)
        
        ; Log output with custom prompt notation
        LogSessionWithPrompt(inputText, processedText, userPrompt)
        
        ; Show completion status
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("Custom processing complete", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        
        return processedText
        
    } catch Error as e {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ Connection failed", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -2000)
        return ""
    }
}

; Custom input box at mouse position
ShowCustomInputBox() {
    ; Get mouse position
    MouseGetPos(&mouseX, &mouseY)
    
    ; Variables to store result (must be declared before GUI creation)
    static userInput := ""
    static submitted := false
    
    ; Reset variables
    userInput := ""
    submitted := false
    
    ; Create a custom GUI at mouse position
    myGui := Gui("+AlwaysOnTop -MaximizeBox -MinimizeBox +ToolWindow")
    myGui.Title := "Enter Custom Prompt"
    myGui.BackColor := "White"
    
    ; Add instruction text
    myGui.Add("Text", "Section", "Enter your prompt:")
    
    ; Add input field - single line (removed r3 which makes it multi-line)
    inputField := myGui.Add("Edit", "w300 vUserPrompt")
    
    ; Add buttons
    okBtn := myGui.Add("Button", "w60 Default", "&OK")  ; Added Default directly here
    cancelBtn := myGui.Add("Button", "x+10 w60", "&Cancel")
    
    ; Store the Hwnd before any destroy operations
    myGui.Show("x" . mouseX . " y" . mouseY)
    guiHwnd := myGui.Hwnd
    
    ; Make the input field focused
    inputField.Focus()
    
    ; Button handler functions
    HandleOK(*) {
        userInput := inputField.Text
        submitted := true
        myGui.Destroy()
    }
    
    HandleCancel(*) {
        myGui.Destroy()
    }
    
    HandleClose(*) {
        myGui.Destroy()
    }
    
    ; Attach event handlers
    okBtn.OnEvent("Click", HandleOK)
    cancelBtn.OnEvent("Click", HandleCancel)
    
    ; Handle window close
    myGui.OnEvent("Close", HandleClose)
    
    ; Wait for GUI to close using the stored Hwnd
    while WinExist("ahk_id " . guiHwnd) {
        Sleep(50)
    }
    
    if (submitted && userInput != "") {
        return userInput
    }
    
    return ""
}

; Process response and replace text in real-time
ProcessAndReplace(response, originalText) {
    try {
        ; Clean response
        cleanResponse := Trim(response, "[]`n`r `t")
        jsonObjects := SplitJSON(cleanResponse)
        
        ; Get mouse position for tooltip
        MouseGetPos(&mouseX, &mouseY)
        
        ; Step 1: Delete the selected text (cursor is now at the position where text was)
        Send("{Delete}")
        
        ; Step 2: Process each chunk and append it at cursor position
        for index, jsonStr in jsonObjects {
            try {
                data := JSON.load(jsonStr)
                if (data.Has("candidates") && data["candidates"].Length > 0) {
                    candidate := data["candidates"][1]
                    if (candidate.Has("content") && candidate["content"].Has("parts") && candidate["content"]["parts"].Length > 0) {
                        newChunk := candidate["content"]["parts"][1]["text"]
                        
                        ; Simply append the new chunk at current cursor position
                        SendText(newChunk)
                        
                        ; Simple writing tooltip
                        ToolTip("Writing...", mouseX + 10, mouseY + 10)
                    }
                }
            } catch {
                continue
            }
        }
        
        ; Build complete text for logging
        fullText := ""
        for index, jsonStr in jsonObjects {
            try {
                data := JSON.load(jsonStr)
                if (data.Has("candidates") && data["candidates"].Length > 0) {
                    candidate := data["candidates"][1]
                    if (candidate.Has("content") && candidate["content"].Has("parts") && candidate["content"]["parts"].Length > 0) {
                        fullText .= candidate["content"]["parts"][1]["text"]
                    }
                }
            } catch {
                continue
            }
        }
        
        return fullText
        
    } catch {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("Processing failed", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -2000)
        return ""
    }
}

; Split JSON helper
SplitJSON(jsonString) {
    jsonObjects := []
    currentObject := ""
    braceCount := 0
    inString := false
    escapeNext := false
    
    Loop Parse, jsonString {
        char := A_LoopField
        
        if (escapeNext) {
            escapeNext := false
            currentObject .= char
            continue
        }
        
        if (char == "\") {
            escapeNext := true
            currentObject .= char
            continue
        }
        
        if (char == '"') {
            inString := !inString
        }
        
        if (!inString) {
            if (char == "{") {
                braceCount++
            } else if (char == "}") {
                braceCount--
            }
        }
        
        currentObject .= char
        
        if (!inString && braceCount == 0 && currentObject != "") {
            currentObject := Trim(currentObject, " `t`n`r,")
            if (currentObject != "") {
                jsonObjects.Push(currentObject)
                currentObject := ""
            }
        }
    }
    
    return jsonObjects
}

; Modified logging function - writes new entries at the top
LogSession(inputText, outputText) {
    timestamp := FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")
    
    ; Clean text to handle special characters
    cleanInput := CleanTextForLogging(inputText)
    
    ; Read existing log content
    existingContent := ""
    if (FileExist(logFile)) {
        existingContent := FileRead(logFile, "UTF-8")
    }
    
    ; Create new log entry
    if (outputText == "") {
        newEntry := "--- " . timestamp . " ---`n"
        newEntry .= "INPUT: " . cleanInput . "`n"
    } else {
        cleanOutput := CleanTextForLogging(outputText)
        newEntry := "OUTPUT: " . cleanOutput . "`n"
        if (inputText == outputText) {
            newEntry .= "RESULT: No changes`n`n"
        } else {
            newEntry .= "RESULT: Corrected`n`n"
        }
    }
    
    ; If this is a new session (input only), add separator and place at top
    if (outputText == "") {
        ; Find the position after the header (after the first empty line)
        headerEnd := InStr(existingContent, "`n`n")
        if (headerEnd > 0) {
            ; Insert new entry after header
            headerPart := SubStr(existingContent, 1, headerEnd + 1)
            restOfContent := SubStr(existingContent, headerEnd + 2)
            newContent := headerPart . newEntry . restOfContent
        } else {
            ; If no header found, just prepend
            newContent := newEntry . existingContent
        }
    } else {
        ; This is the output part, find the most recent INPUT entry and add OUTPUT after it
        lines := StrSplit(existingContent, "`n")
        newLines := []
        outputAdded := false
        
        for index, line in lines {
            newLines.Push(line)
            ; If we find an INPUT line that doesn't have an OUTPUT yet, add our OUTPUT
            if (!outputAdded && RegExMatch(line, "^INPUT:") && (index == lines.Length || !RegExMatch(lines[index + 1], "^OUTPUT:"))) {
                newLines.Push("OUTPUT: " . CleanTextForLogging(outputText))
                if (inputText == outputText) {
                    newLines.Push("RESULT: No changes")
                } else {
                    newLines.Push("RESULT: Corrected")
                }
                newLines.Push("")  ; Add empty line after complete entry
                outputAdded := true
            }
        }
        
        newContent := ""
        for index, line in newLines {
            newContent .= line
            if (index < newLines.Length)
                newContent .= "`n"
        }
    }
    
    ; Write the complete new content back to file
    FileDelete(logFile)
    FileAppend(newContent, logFile, "UTF-8")
}

; Logging function for custom prompt sessions
LogSessionWithPrompt(inputText, outputText, customPrompt) {
    timestamp := FormatTime(A_Now, "yyyy-MM-dd HH:mm:ss")
    
    ; Clean text to handle special characters
    cleanInput := CleanTextForLogging(inputText)
    cleanPrompt := CleanTextForLogging(customPrompt)
    
    ; Read existing log content
    existingContent := ""
    if (FileExist(logFile)) {
        existingContent := FileRead(logFile, "UTF-8")
    }
    
    ; Create new log entry
    if (outputText == "") {
        newEntry := "--- " . timestamp . " [CUSTOM] ---`n"
        newEntry .= "PROMPT: " . cleanPrompt . "`n"
        newEntry .= "INPUT: " . cleanInput . "`n"
    } else {
        cleanOutput := CleanTextForLogging(outputText)
        newEntry := "OUTPUT: " . cleanOutput . "`n"
        newEntry .= "RESULT: Custom processed`n`n"
    }
    
    ; If this is a new session (input only), add separator and place at top
    if (outputText == "") {
        ; Find the position after the header (after the first empty line)
        headerEnd := InStr(existingContent, "`n`n")
        if (headerEnd > 0) {
            ; Insert new entry after header
            headerPart := SubStr(existingContent, 1, headerEnd + 1)
            restOfContent := SubStr(existingContent, headerEnd + 2)
            newContent := headerPart . newEntry . restOfContent
        } else {
            ; If no header found, just prepend
            newContent := newEntry . existingContent
        }
    } else {
        ; This is the output part, find the most recent INPUT entry and add OUTPUT after it
        lines := StrSplit(existingContent, "`n")
        newLines := []
        outputAdded := false
        
        for index, line in lines {
            newLines.Push(line)
            ; If we find an INPUT line that doesn't have an OUTPUT yet, add our OUTPUT
            if (!outputAdded && RegExMatch(line, "^INPUT:") && (index == lines.Length || !RegExMatch(lines[index + 1], "^OUTPUT:"))) {
                newLines.Push("OUTPUT: " . CleanTextForLogging(outputText))
                newLines.Push("RESULT: Custom processed")
                newLines.Push("")  ; Add empty line after complete entry
                outputAdded := true
            }
        }
        
        newContent := ""
        for index, line in newLines {
            newContent .= line
            if (index < newLines.Length)
                newContent .= "`n"
        }
    }
    
    ; Write the complete new content back to file
    FileDelete(logFile)
    FileAppend(newContent, logFile, "UTF-8")
}

; Clean text for proper logging - simplified approach
CleanTextForLogging(text) {
    if (text == "")
        return ""
        
    cleanText := text
    
    try {
        ; Replace common problematic Unicode characters using Chr() codes
        cleanText := StrReplace(cleanText, Chr(8220), '"')    ; " Left double quote
        cleanText := StrReplace(cleanText, Chr(8221), '"')    ; " Right double quote
        cleanText := StrReplace(cleanText, Chr(8216), "'")    ; ' Left single quote
        cleanText := StrReplace(cleanText, Chr(8217), "'")    ; ' Right single quote
        cleanText := StrReplace(cleanText, Chr(8212), "--")   ; — Em dash
        cleanText := StrReplace(cleanText, Chr(8211), "-")    ; – En dash
        cleanText := StrReplace(cleanText, Chr(8230), "...")  ; … Ellipsis
        cleanText := StrReplace(cleanText, Chr(8226), "*")    ; • Bullet point
        cleanText := StrReplace(cleanText, Chr(8482), "(TM)") ; ™ Trademark
        cleanText := StrReplace(cleanText, Chr(174), "(R)")   ; ® Registered
        cleanText := StrReplace(cleanText, Chr(169), "(C)")   ; © Copyright
    } catch Error as e {
        ; If cleaning fails, return original text
        return text
    }
    
    return cleanText
}

; Main hotkey - Alt+P (Proofreading)
!p:: {
    ; Get selected text
    oldClipboard := A_Clipboard
    A_Clipboard := ""
    Send("^c")
    
    if (!ClipWait(1)) {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ No text selected", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        return
    }
    
    selectedText := A_Clipboard
    A_Clipboard := oldClipboard
    
    if (selectedText == "" || StrLen(Trim(selectedText)) < 1) {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ No text selected", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        return
    }
    
    ; The text is already selected from the ^c operation above
    ; We don't need to reselect it, just start proofreading
    ; The selection will be replaced directly
    
    ; Start proofreading
    ProofreadText(selectedText, geminiAPIkey)
}

; NEW HOTKEY - Alt+C (Custom prompt)
!c:: {
    ; Get selected text
    oldClipboard := A_Clipboard
    A_Clipboard := ""
    Send("^c")
    
    if (!ClipWait(1)) {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ No text selected", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        return
    }
    
    selectedText := A_Clipboard
    A_Clipboard := oldClipboard
    
    if (selectedText == "" || StrLen(Trim(selectedText)) < 1) {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ No text selected", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        return
    }
    
    ; Show custom input box at mouse position
    userPrompt := ShowCustomInputBox()
    
    if (userPrompt == "") {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("❌ No prompt entered", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
        return
    }
    
    ; Process with custom prompt
    ProcessWithCustomPrompt(selectedText, userPrompt, geminiAPIkey)
}

; View log - Alt+L
!l:: {
    if (FileExist(logFile)) {
        Run("notepad.exe " . logFile)
    } else {
        MouseGetPos(&mouseX, &mouseY)
        ToolTip("📄 No log file yet", mouseX + 10, mouseY + 10)
        SetTimer(() => ToolTip(), -1500)
    }
}

; Initialize
InitializeLog()

; Simple startup message
MouseGetPos(&mouseX, &mouseY)
ToolTip("📝 ProofixAI is ready!`nAlt+P: Proofread`nAlt+C: Custom prompt`nAlt+L: View log", mouseX + 10, mouseY + 10)

SetTimer(() => ToolTip(), -4000)
