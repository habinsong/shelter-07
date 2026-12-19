--!strict
-- 이전 거주자의 벽 글귀. 새벽마다 한 줄 바뀐다.
local Ctx = require(script.Parent.Parent.Core.Context)
local Build = require(script.Parent.Build)
local Models = require(script.Parent.Models)
local Story = require(Ctx.Shared.Config.Story)

local StoryBoard = {}
local label: TextLabel?

function StoryBoard.build(parent: Model)
	local board = Models.spawn(parent, "StoryBoard", CFrame.new(-8, 11.6, -14) * CFrame.Angles(0, math.pi, 0))
	label = Build.stencil(Models.mesh(board, "StoryBoard_Slate"), "", Enum.NormalId.Front, Ctx.Palette.Fluorescent, 0.7)
end

function StoryBoard.set(day: number, total: number)
	if label then
		label.Text = Story.chapter(day, total).wall
	end
end

function StoryBoard.clear()
	if label then
		label.Text = ""
	end
end

return StoryBoard
