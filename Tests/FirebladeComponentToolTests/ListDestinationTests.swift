import Testing

@testable import FirebladeComponentTool

@Suite struct ListDestinationTests {
    @Test func splitsAtTheLastDot() throws {
        let destination = try #require(ListDestination(argument: "Engine.Scene.componentTypes"))

        #expect(destination == ListDestination(type: "Engine.Scene", property: "componentTypes"))
    }

    @Test(arguments: ["", "Scene", "Scene.", ".types", "Scene types"])
    func rejectsADestinationWithoutATypeAndAProperty(argument: String) {
        #expect(ListDestination(argument: argument) == nil)
    }
}
