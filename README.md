# Emberborn

2D 횡스크롤 싱글 플레이어 액션 RPG 프로토타입 (Godot 4).

- 반격(패리)·회피·다양한 무기를 활용한 전투
- 오픈월드에 가까운 2D 탐험
- Godot로 프로토타입 → 이후 Unity로 본 개발

## 필요한 것

- **Godot 4.7.2** (표준판, .NET 아님) — 이 PC에는 `D:\Tools\Godot\` 에 설치되어 있습니다.

## 프로젝트 여는 법 (에디터)

1. `D:\Tools\Godot\godot.exe` 를 더블클릭합니다.
2. 프로젝트 매니저 창에서 **가져오기(Import)** 를 누릅니다.
3. `D:\emberborn\project.godot` 파일을 선택하고 **열기/편집** 을 누릅니다.
4. 에디터 오른쪽 위 ▶ (또는 F5) 를 누르면 메인 씬이 실행됩니다.

## 명령줄에서 실행

새 터미널(PowerShell)을 열고:

```powershell
godot --path D:\emberborn            # 게임 실행
godot --path D:\emberborn -e         # 에디터로 열기
godot_console --headless --path D:\emberborn --import   # 리소스 가져오기만(창 없음)
```

## 폴더 구조

```
project.godot     Godot 프로젝트 설정
scenes/           씬(.tscn) 파일
scripts/          GDScript(.gd) 파일
```

`.godot/` 폴더는 Godot가 자동으로 만드는 캐시라서 git에 올리지 않습니다.
