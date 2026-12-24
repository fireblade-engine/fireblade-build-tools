import Foundation
import Testing

@testable import FirebladeBuildTool

@Suite struct MemberNameTests {
    @Test(arguments: [
        ("Menu", "menu"),
        ("menu", "menu"),
        ("Main Menu", "mainMenu"),
        ("main-menu", "mainMenu"),
        ("main_menu", "mainMenu"),
        (" (Main)  menu! ", "mainMenu"),
        ("MainMenu", "mainMenu"),
        ("HUDDemo", "hudDemo"),
        ("UI", "ui"),
        ("UI Demo", "uiDemo"),
        ("Demo UI", "demoUI"),
        ("UI2", "ui2"),
        ("ALevel", "aLevel"),
        ("Level1", "level1"),
        ("Level 1", "level1"),
        ("Übung", "übung"),
        ("水 Level", "水Level"),
        // A word that Swift reserves only in a declaration is a name after a dot.
        ("Default", "default"),
        ("Class", "class")
    ])
    func startsEachWordAfterTheFirstWithACapital(fileName: String, name: String) throws {
        #expect(try MemberName(fileName: fileName).text == name)
    }

    /// Swift compares the scalars of names, so both ways to store an accent must give the same scalars.
    @Test func givesOneNameForBothUnicodeForms() throws {
        let composed = try MemberName(fileName: "Caf\u{E9}")
        let decomposed = try MemberName(fileName: "Cafe\u{301}")

        #expect(composed.text.unicodeScalars.elementsEqual("caf\u{E9}".unicodeScalars))
        #expect(decomposed.text.unicodeScalars.elementsEqual("caf\u{E9}".unicodeScalars))
    }

    @Test(arguments: ["", " ", "---", "🎮"])
    func refusesANameWithoutLettersAndDigits(fileName: String) {
        #expect(throws: MemberName.Error.empty) { try MemberName(fileName: fileName) }
    }

    @Test(arguments: ["3", "3D Demo", "- 1"])
    func refusesANameThatStartsWithADigit(fileName: String) {
        #expect(throws: MemberName.Error.startsWithDigit) { try MemberName(fileName: fileName) }
    }

    @Test(arguments: [("Self", "self"), ("init", "init")])
    func refusesWhatSwiftDoesNotTakeAsANameAfterADot(fileName: String, name: String) {
        #expect(throws: MemberName.Error.notUsable(name)) { try MemberName(fileName: fileName) }
    }

    @Test func writesReservedWordsInBackticksWhereTheyAreDeclared() throws {
        #expect(try MemberName(fileName: "Default").declaration == "`default`")
        #expect(try MemberName(fileName: "Menu").declaration == "menu")
    }
}
