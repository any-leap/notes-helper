import Foundation

func runAppleScript(_ script: String) -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    process.arguments = ["-e", script]
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = Pipe()
    do {
        try process.run()
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    } catch {
        return "错误：\(error.localizedDescription)"
    }
}

func listFolders() {
    let result = runAppleScript("""
    tell application "Notes"
        set folderNames to {}
        repeat with f in every folder
            set end of folderNames to name of f
        end repeat
        set AppleScript's text item delimiters to linefeed
        return folderNames as text
    end tell
    """)
    print(result)
}

func listNotes(folderName: String) {
    let result = runAppleScript("""
    tell application "Notes"
        try
            set noteNames to {}
            repeat with n in every note in folder "\(folderName)"
                set noteDate to modification date of n
                set dateStr to (year of noteDate as text) & "-" & text -2 thru -1 of ("0" & (month of noteDate as integer) as text) & "-" & text -2 thru -1 of ("0" & (day of noteDate as text))
                set end of noteNames to dateStr & " | " & name of n
            end repeat
            set AppleScript's text item delimiters to linefeed
            return noteNames as text
        on error
            return "错误：找不到文件夹「\(folderName)」"
        end try
    end tell
    """)
    print(result)
}

func readNote(folderName: String, noteName: String) {
    let result = runAppleScript("""
    tell application "Notes"
        try
            return plaintext of note "\(noteName)" in folder "\(folderName)"
        on error
            return "错误：找不到笔记「\(noteName)」（文件夹「\(folderName)」）"
        end try
    end tell
    """)
    print(result)
}

func searchNotes(keyword: String) {
    let result = runAppleScript("""
    tell application "Notes"
        set results to {}
        repeat with n in every note
            if name of n contains "\(keyword)" or plaintext of n contains "\(keyword)" then
                set folderName to name of container of n
                set end of results to "[" & folderName & "] " & name of n
            end if
        end repeat
        if (count of results) = 0 then
            return "未找到包含「\(keyword)」的笔记"
        end if
        set AppleScript's text item delimiters to linefeed
        return results as text
    end tell
    """)
    print(result)
}

func printUsage() {
    print("""
    notes - 备忘录管理工具

    用法:
      notes folders                        列出所有文件夹
      notes list <文件夹名>                 列出文件夹下的笔记
      notes read <文件夹名> <笔记名>         读取笔记内容
      notes search <关键词>                 搜索所有笔记（标题和内容）
    """)
}

// Main
let args = CommandLine.arguments
guard args.count >= 2 else {
    printUsage()
    exit(0)
}

switch args[1] {
case "folders":
    listFolders()
case "list":
    guard args.count >= 3 else { print("用法: notes list <文件夹名>"); exit(1) }
    listNotes(folderName: args[2])
case "read":
    guard args.count >= 4 else { print("用法: notes read <文件夹名> <笔记名>"); exit(1) }
    readNote(folderName: args[2], noteName: args[3])
case "search":
    guard args.count >= 3 else { print("用法: notes search <关键词>"); exit(1) }
    searchNotes(keyword: args[2])
default:
    printUsage()
}
