import Testing
@testable import Lyric

@MainActor
struct PopoverTabTests {
    @Test func findsTheTabUnderThePointer() {
        #expect(PopoverTab.nearest(to: 10, width: 300) == .lyrics)
        #expect(PopoverTab.nearest(to: 150, width: 300) == .upNext)
        #expect(PopoverTab.nearest(to: 299, width: 300) == .playlists)
        #expect(PopoverTab.nearest(to: -40, width: 300) == .lyrics)
        #expect(PopoverTab.nearest(to: 900, width: 300) == .playlists)
    }

    @Test func pagesMoveTheWayThePillMoves() {
        let direction = PageDirection()
        direction.move(to: .lyrics)
        direction.move(to: .playlists)
        #expect(direction.sign == 1)
        direction.move(to: .playlists)
        #expect(direction.sign == 1)
        direction.move(to: .upNext)
        #expect(direction.sign == -1)
    }
}
