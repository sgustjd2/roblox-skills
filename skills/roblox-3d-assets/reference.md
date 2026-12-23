# 3D 에셋 참고: 장신구, 팀 옷, 터레인, Blender

## 장신구(Accessory) 만들기
1. 파트·메시로 모양을 만든다.
2. 기준 파트 하나의 이름을 `Handle`로, 나머지 파트를 Handle 하위에 넣고 Weld(Model 탭 Create > Weld, 또는 `WeldConstraint`). 재질이 같으면 Union 해서 Handle 하나로 써도 된다.
3. 모든 파트 `Anchored=false`, `CanCollide=false`, `Massless=true`(Massless는 보강).
4. `Accessory` 인스턴스를 만들고 Handle을 그 안에 넣는다.
5. 착용 위치: Studio의 Avatar 탭 `Accessory Fitting Tool`(화면에서 확인) 사용. 영상은 플러그인 `Accessory Grip Editor`(roblox.com/library/4754059406). Handle에 `HatAttachment`, `BodyBackAttachment` 같은 캐릭터 부착점과 같은 이름의 Attachment를 두면 자동으로 맞춰진다(보강).
6. 전원 착용만 필요하면 Accessory를 `StarterPlayer > StarterCharacterScripts`에 넣는다(영상 방식).

손에 드는 소품을 애니메이션용 더미에 붙일 때는 Moon의 `Easy Weld`(Join In Place)를 쓴다.

## 팀별 옷·장비: Script(ServerScriptService)
템플릿: `ServerStorage/TeamGear/<팀 이름>/` 아래에 Accessory(헬멧·조끼). 셔츠·바지는 아바타 상점 ID.

```lua
local Players = game:GetService("Players")
local gear = game:GetService("ServerStorage"):WaitForChild("TeamGear")

local UNIFORM = { -- 팀 이름 → 카탈로그 에셋 ID
	["Red"] = { Shirt = 0, Pants = 0 },
}

local function dress(player, character)
	local team = player.Team
	if not team then return end
	local humanoid = character:WaitForChild("Humanoid")

	local uniform = UNIFORM[team.Name]
	if uniform then
		local desc = humanoid:GetAppliedDescription()
		desc.Shirt, desc.Pants = uniform.Shirt, uniform.Pants
		local ok, err = pcall(humanoid.ApplyDescriptionAsync, humanoid, desc)
		if not ok then warn("uniform failed", err) end
	end

	local folder = gear:FindFirstChild(team.Name)
	if folder then
		for _, item in folder:GetChildren() do
			humanoid:AddAccessory(item:Clone())
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		dress(player, character)
	end)
end)
```
기존 머리를 새 헤어로 교체할 때(영상: 새 헤어 Accessory 하위 Script): 위 `dress`에서 새 헤어를 붙이기 **전에**
```lua
for _, item in character:GetChildren() do
	local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
	if handle and handle:FindFirstChild("HairAttachment") then
		item:Destroy()
	end
end
```
조끼가 몸을 뚫거나 가려지면 R6/블록형 기준으로 만든 에셋인지 확인하고, Game Settings > Avatar의 타입·스케일을 맞춘다.

## 터레인 기초 (섬 만들기)
Home 탭 `Editor`(Terrain Editor) > Edit 탭:
1. `Draw` + Add, 구 브러시, Base Size 키우기, Material(Sand) → 덩어리를 만든다. 실수는 Ctrl+Z, 깎기는 Subtract.
2. `Flatten`: Fixed Plane 켜고 Plane Position Y(영상 20~30) → 걸어다닐 평지.
3. 다시 `Draw`로 낮은 언덕·굴곡을 더해 자연스럽게.
4. `Fill`: Material Water, 박스 Position/Size를 넓게, 섬이 잠기지 않게 높이 조정 → Apply.
5. `Paint`: Grass 등으로 칠하기.
물 설정은 Explorer `Terrain` 속성의 `WaterColor`, `WaterTransparency`, `WaterWaveSize`, `WaterWaveSpeed`.
메뉴 배치는 버전에 따라 다를 수 있다.

## Blender → Studio
1. Blender: Low-poly 유지(메시당 20,000 삼각형 이하), 스케일·회전 적용(Ctrl+A), 원점 정리(보강).
2. File > Export > FBX(.fbx). 리그는 본 스케일 1,1,1.
3. Studio File > Import: 미리보기에서 크기(`Scale Unit`, 기본 Studs), 방향(`World Forward/Up`), `Anchored`, `Creator`(그룹 게임이면 그룹) 확인 후 Import.
4. MeshPart의 `CollisionFidelity`를 용도에 맞게(장식 `Box`, 통과 구조 `Precise...`), 장식은 `CanCollide=false`(보강).

Studio → Blender: Explorer에서 모델 우클릭 > `Export Selection`(OBJ + 텍스처 PNG).

## 검증
- Play에서 팀을 바꿔 리스폰하며 옷·장비가 팀대로 입혀지는지, 중복 착용이 없는지.
- 장신구가 점프·애니메이션 중 따라 움직이고 캐릭터를 밀거나 넘어뜨리지 않는지.
- R6, R15 둘 다 위치 확인. 임포트 메시의 크기·방향·충돌 확인.

## 출처 (✔ = 화면 확인)
- ✔ 장신구 제작 https://youtu.be/7dW5udn1VqA · ✔ 전원 착용·헤어 교체 https://youtu.be/hBBF1TywmaI
- 팀 옷 https://youtu.be/2JDqUaG-MRA · ✔ 팀 장신구 https://youtu.be/mUxP5dycX_g
- ✔ 터레인 https://youtu.be/1eDddYydhlw (참고 문서 https://create.roblox.com/docs/tutorials/core/building/create-an-environment-with-terrain, 직접 열람 안 함)
