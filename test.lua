-- A test drives the tool as a user would, and checks the session. Run it with: OpenECS/OpenECS --test test.lua
-- Every build of OpenECS runs tests; a Debug build also finds mistakes in the memory of plugins in C.

-- the board's saved state, in the session that quitting would save now
local function board(test)
  return test.session().workspaces[1].windows[1][1].panels[1].state
end

return {
  preset = "preset.lua",
  run = function(test)
    local panel = test.rect(1)

    -- the title bar's hint names the functions by the keys that run them: the preset's Ctrl+D comes before the plugin's Delete
    test.match(test.hint(), "Type a note and press Return. Ctrl+D removes the chosen note, and Alt+W, N writes another from anywhere", "the hint")

    -- a click in the field gives it the keys; typed text and Return add a note, and the field lets the keys go
    for _, note in ipairs({ "Buy milk", "Call home" }) do
      test.click(panel.x + 40, panel.y + 30)
      test.text(note)
      test.key("Return")
    end
    test.match(board(test), { notes = { "Buy milk", "Call home" } }, "after two notes")
    test.match(test.panel(1), { title = "Notes (2)" })

    -- no field has the keys, so Delete reaches the board's binding, which removes the chosen note, the first
    test.key("Delete")
    test.match(board(test), { notes = { "Call home" } }, "after Delete")

    -- emptying the board keeps selection at 1, so the next added note can be removed right away
    test.key("Delete")
    test.match(board(test), { notes = {} }, "after removing the last note")
    test.click(panel.x + 40, panel.y + 30)
    test.text("Call home")
    test.key("Return")
    test.match(board(test), { notes = { "Call home" } }, "added after empty")
    test.key("Delete")
    test.match(board(test), { notes = {} }, "removed again after empty")
    test.click(panel.x + 40, panel.y + 30)
    test.text("Call home")
    test.key("Return")

    -- N after the prefix gives the board's field the keys, from any panel, and so does the menu Notes
    local pulse = test.rect(2)
    test.click(pulse.x + 20, pulse.y + 20)
    test.key("Alt+W")
    test.key("N")
    test.text("Water the plants")
    test.key("Return")
    test.match(board(test), { notes = { "Call home", "Water the plants" } }, "after a note written with N")

    -- what other plugins call: a note that is added, and a text that is none, which is a misuse
    test.match(test.call("notes.add", "Read a book"), true, "notes.add")
    test.match(#board(test).notes, 3, "the note that a plugin added")
    local called, reason = pcall(test.call, "notes.add", "")
    test.match({ called, reason:find("notes.add takes a text.", 1, true) ~= nil }, { false, true }, reason)
    test.misuses() -- takes the misuse that was made on purpose, as a test fails on one

    -- the C plugin's panel opened beside it
    test.match(test.panel(2), { type = "pulse_c.panel" })
  end,
}
