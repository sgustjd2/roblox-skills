---
name: roblox-blender-props
description: "Blender로 로블록스 게임용 로우폴리 소품을 만들어 Studio로 가져올 때: 모델링, 팔레트 텍스처, UV, 노멀 뒤집힘, 원점·스케일 적용, FBX/GLB 내보내기, 3D Importer, 삼각형 한도. low poly, Blender export, MeshPart, Reimport"
---
# Blender 소품 → Roblox Studio

## 언제 쓰나
파트로 만들기 어려운 소품을 Blender에서 만들어 게임에 넣을 때. 파트·Union 모델링과 무료 모델 점검은 `roblox-3d-assets`, 판매용 액세서리는 `roblox-ugc-accessory`(한도가 4,000 삼각형으로 다름), 리그·애니메이션은 `roblox-animation`.

## 한도 (공식, 2026-12-22 확인)
| 항목 | 값 |
|---|---|
| 삼각형 | 메시 1개당 20,000 이하. 반복 배치 소품은 수백~2천 권장(보강) |
| 형태 | 구멍 없이 닫힌 메시, 두께 0 금지, 되도록 사각면 |
| 머티리얼·UV | 메시당 머티리얼 1개, UV 세트 1개, 0~1 범위. 겹치는 UV는 허용 |
| 텍스처 권장 크기 | 5스터드 256px, 10스터드 512px, 20스터드 1024px. png/jpg/tga/bmp |

## 작업 순서
### 1. 장면 준비
- Scene 속성 > Units > Unit System `None`. 1 단위 = 1 스터드로 만든다. 캐릭터 키는 약 5 스터드.
- 비율이 걱정되면 Studio에서 Rig를 원점에 두고 우클릭 `Export Selection`(OBJ)으로 가져와 옆에 둔다. 내보낼 때는 뺀다.

### 2. 로우폴리 모델링
원기둥은 추가 직후 좌하단 패널에서 Vertices 8~18, Ico Sphere는 Subdivisions 1~2로 낮춘다. 나중에 줄이는 것보다 쉽다.

| 하고 싶은 것 | 조작 (편집 모드) |
|---|---|
| 이동·크기·회전, 축 고정 | `G` `S` `R` + `X/Y/Z`, 축 제외는 `Shift+축` |
| 면 뽑기 / 안쪽 테두리 / 모서리 둥글게 | `E` / `I` / `Ctrl+B` |
| 단 나누기 / 줄 전체 선택 | `Ctrl+R` / `Alt+클릭` |
| 부드럽게 끌기 | `O`(비례 편집) + `G`, 휠로 범위 |
| 빈 면 채우기 / 점 합치기 | `F` / `M` > By Distance |
| 분리 / 합치기 | `P` > Selection / 오브젝트 모드 `Ctrl+J` |

- 바위: Ico Sphere 1단계 → 찌그러뜨리기 → 바닥 점을 지우고 `F`로 막아 평평하게.
- 나무: 8각 원기둥(루프컷 3개, 위로 갈수록 좁게) + 8각 원뿔 3개를 크기 줄여 쌓기. 잎 덩어리는 Ico Sphere를 비례 편집으로 변형.
- 좌우 대칭은 Mirror 모디파이어(Clipping 켬)로 반만 만든다.
- 서로 파고든 단단한 덩어리는 굳이 합치지 않아도 된다. 끝까지 안 보이는 면은 지우는 대신 닫아 둔다(열린 메시는 공식 규격 위반).
- 통계(Viewport Overlays > Statistics)를 켜고 삼각형 수를 본다. 많으면 불필요한 엣지를 `X` > Dissolve Edges, 급하면 Decimate 0.5부터. 납작한 면이 무너지는지 본다.

### 3. 색 입히기 (하나 고르기)
| 방식 | 언제 | 주의 |
|---|---|---|
| Studio에서 색칠 | 색이 2~5개, 게임 중 색을 바꿀 때 | 색별로 `P`로 분리하고 FBX/GLB로 내보내야 MeshPart가 나뉜다 |
| 팔레트 텍스처 | 색이 여러 개인 소품 묶음 | 면을 고르고 `U` > Project From View, UV를 `S` `0`으로 한 점까지 줄여 색칸 안에 둔다. 그라데이션을 원하면 줄이지 않는다 |
| 그림·PBR | 나뭇결, 때, 금속 | `U` > Smart UV Project(Island Margin 약간) 후 칠하거나 굽는다. PBR 맵 연결은 Principled BSDF |

Blender 머티리얼의 Base Color 숫자만 지정하면 Studio에 색이 온다고 기대하지 않는다. Image Texture로 연결하거나 아래 스크립트로 팔레트를 만든다. 팔레트 이미지는 직접 만든 것을 쓴다(영상의 다운로드 파일은 권리 확인 필요).

### 4. 내보내기 전 정리
1. 모디파이어 적용, `Ctrl+A` > Rotation & Scale.
2. 원점: 바닥에 놓는 물건은 바닥 중앙, 문·뚜껑은 경첩 축. (점 선택 → 3D 커서 이동 → Object > Set Origin > Origin to 3D Cursor)
3. Overlays > Face Orientation. 바깥이 전부 파란색이어야 한다. 빨간 면은 Studio에서 투명해 보인다. 전체 선택 후 `Shift+N`, 남은 면만 `Alt+N` > Flip.
4. 오브젝트 모드로 나온 뒤 필요한 것만 선택한다.

### 5. 내보내기
- **FBX**: Selected Objects 켬, Path Mode `Copy` + Embed Textures, **Apply Scalings `FBX Unit Scale`**, Add Leaf Bones 끔, Bake Animation 끔.
- **GLB**: 스케일 설정이 필요 없다. 다만 Studio에서 Model 안에 Model이 한 겹 더 생긴다.
- OBJ: 여러 오브젝트가 한 덩어리로 들어오고 텍스처 전달이 제한적이라 피한다.

### 6. Studio 가져오기
File > Import (Home 탭 `Import`) → 미리보기에서 확인.
- File Geometry: 표시된 크기가 Blender 치수와 같은지, `Scale Unit = Stud`.
- File Transform: World Forward `Front`, World Up `Top`.
- File General: `Creator`(그룹 게임이면 그룹), `Anchored` 켬. 시험 중이면 `Upload to Roblox`를 꺼서 자산이 쌓이지 않게 한다.
- 여러 파일은 가져오기 대기열에서 `Apply settings to all`.
- 가져온 뒤 MeshPart: 장식은 `CollisionFidelity=Box` 또는 `CanCollide=false`, 통과·올라타는 물건만 Precise. 멀리서 많이 쓰면 `RenderFidelity=Automatic`(보강).
- 고칠 때는 같은 파일 이름·메시 이름으로 덮어쓰고 모델 우클릭 `Reimport`. 메시 이름을 바꾸면 새 MeshPart가 추가되고 옛것이 남는다.

## 코드 패턴: 팔레트 생성 + 검사 + FBX 한 번에
머티리얼에 Base Color만 지정해 모델링하고 아래를 실행한다. 색마다 팔레트 칸을 만들어 UV를 옮기고, 머티리얼을 1개로 줄이고, 열린 메시·면적 0·안팎 뒤집힘·삼각형 수를 검사한다. 실패하면 FBX를 만들지 않는다. .blend 원본은 저장하지 않으므로 바뀌지 않는다. (직접 작성. Blender 4.2에서 정상·열린 메시 두 경우 실행 확인)

```powershell
& "C:\Program Files\Blender Foundation\Blender 4.2\blender.exe" -b --factory-startup --python-exit-code 1 crate.blend -P export_prop.py -- .\out Crate
```
```python
# blender -b prop.blend -P export_prop.py -- <출력폴더> <이름>
import bpy, bmesh, math, os, sys
OUT, NAME = sys.argv[sys.argv.index("--") + 1:][:2]
OUT = os.path.abspath(OUT)
CELL, GRID, MAX_TRIS = 32, 8, 20000          # 256px 팔레트, 최대 64색

def to_srgb(c):                              # Base Color는 선형값, PNG는 sRGB
    return 12.92 * c if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055

def base_color(m):
    b = m and m.use_nodes and m.node_tree.nodes.get("Principled BSDF")
    return tuple(round(x, 4) for x in (b.inputs["Base Color"].default_value if b else (.8, .8, .8))[:3])

objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.visible_get()]
assert objs, "내보낼 메시가 없음"
bpy.ops.object.select_all(action="DESELECT")
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.object.convert(target="MESH")        # 모디파이어 적용
bpy.ops.object.make_single_user(object=True, obdata=True)
bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

colors = sorted({base_color(m) for o in objs for m in (o.data.materials or [None])})
assert len(colors) <= GRID * GRID, "색이 64개를 넘음"
size = CELL * GRID
img = bpy.data.images.new(NAME + "_Color", size, size)
px = [1.0] * (size * size * 4)
for i, c in enumerate(colors):
    x0, y0 = i % GRID * CELL, i // GRID * CELL
    for y in range(y0, y0 + CELL):
        for x in range(x0, x0 + CELL):
            px[(y * size + x) * 4:(y * size + x) * 4 + 3] = [to_srgb(v) for v in c]
img.pixels = px
img.filepath_raw = os.path.join(OUT, NAME + "_Color.png"); img.file_format = "PNG"; img.save()

mat = bpy.data.materials.new(NAME); mat.use_nodes = True
tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = img
mat.node_tree.links.new(tex.outputs[0], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])

for o in objs:
    me = o.data
    cell = [colors.index(base_color(m)) for m in me.materials] or [colors.index(base_color(None))]
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    uv = me.uv_layers.new(name="UVMap").data
    for p in me.polygons:
        i = cell[min(p.material_index, len(cell) - 1)]
        for k in p.loop_indices: uv[k].uv = ((i % GRID + .5) / GRID, (i // GRID + .5) / GRID)
    me.materials.clear(); me.materials.append(mat)
    for p in me.polygons: p.material_index = 0
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    tris, opened = len(bm.faces), sum(not e.is_manifold for e in bm.edges)
    flat, inside = sum(f.calc_area() < 1e-8 for f in bm.faces), bm.calc_volume(signed=True) < 0
    bm.free()
    print(f"CHECK {o.name}: tris={tris} open={opened} zero_area={flat} inside_out={inside} "
          f"studs={tuple(round(v, 2) for v in o.dimensions)}")
    assert tris <= MAX_TRIS and not opened and not flat and not inside, o.name

bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, NAME + ".fbx"), use_selection=True,
    apply_scale_options="FBX_SCALE_UNITS", path_mode="COPY", embed_textures=True,
    add_leaf_bones=False, bake_anim=False)
```
Image Texture를 이미 쓴 모델에는 쓰지 않는다(색으로 대체된다).

## 함정·자주 나는 오류
| 증상 | 원인·해결 |
|---|---|
| Studio에서 100배 크다 | FBX 기본 설정. `FBX Unit Scale`로 다시 내보내거나 GLB 사용. 차선은 Scale 0.01. 두 방법을 같이 쓰지 않는다 |
| 일부가 투명하거나 안쪽만 보인다 | 노멀 뒤집힘(4번). `Double Sided`는 비용이 커서 임시 확인용 |
| 회색으로 들어온다 | Embed Textures 누락, 이미지 검수 대기. Asset Manager로 올려 `TextureID`에 지정 |
| 색칸 경계 색이 샌다 | UV가 칸 경계에 닿음. 칸 가운데로. 그림 텍스처는 UV 밖으로 여백을 칠한다 |
| 여러 부분이 한 색으로만 칠해진다 | `Ctrl+J`로 합쳐졌거나 OBJ. 분리 후 FBX |
| no vertices found | 편집 모드에서 내보냄 |
| 앞뒤가 180° 반대 | 축 설정 차이. 앞면 표시가 있는 상자로 한 번 확인하고 그 설정을 고정 |

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| FBX Scale `.02` + Apply Transform, 또는 Studio에서 100분의 1로 축소 | `FBX Unit Scale`(공식 권장) 또는 GLB |
| MeshPart 삽입 후 MeshId 파일 선택, Asset Manager Bulk Import | Import(3D Importer)와 대기열 |
| "10,000 / 50,000까지 된다" | 20,000 삼각형 |
| Normals > Auto Smooth(4.0 이하) | 우클릭 Shade Auto Smooth(4.1 이상, Smooth by Angle 모디파이어) |
| 버전마다 새로 가져오기 | Reimport |

## 검증 (Studio Play)
- 캐릭터 옆에서 크기, 네 방향에서 투명한 면, 실제 조명에서 색을 본다.
- 걸어가 부딪쳐 보고, 문·통로에 걸리지 않는지 본다. 뷰포트의 충돌 형상 표시(Collision fidelity)를 켜고 확인한다(메뉴 위치 미확인).
- 모바일 에뮬레이터에서 소품을 실제 개수만큼 깔고 프레임을 본다(`Shift+F5` 통계, 보강).

## 출처 (✔ = 화면 확인)
- SmartyRBX https://youtu.be/W337AL7n3dc · ✔ Gamer M8 https://youtu.be/HCdEbF0f02A
- RoBuilder https://youtu.be/vbXVLmSpQe4 · GKRoblox https://youtu.be/fwvhGMZV1sw
- ✔ ithappy https://youtu.be/OwPm4BTSeqo · ✔ Azaph(자막 없음, 화면만) https://youtu.be/JoykuXaPpWk
- 공식(2026-12-22 확인): https://create.roblox.com/docs/art/blender · https://create.roblox.com/docs/studio/importer · https://create.roblox.com/docs/art/modeling/specifications · https://create.roblox.com/docs/art/modeling/texture-specifications · https://create.roblox.com/docs/art/modeling/export-requirements · https://create.roblox.com/docs/art/modeling/reimport
