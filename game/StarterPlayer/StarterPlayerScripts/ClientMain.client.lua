--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerScripts = player:WaitForChild("PlayerScripts")

local selectionModule = script.Parent:WaitForChild("SelectionController")
local SelectionController = require(selectionModule)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
SelectionController.init(remotes, player)
