# 메인 메뉴 → 게임 씬으로 넘길 선택 (새 게임 / 이어하기)
class_name GameSession
extends RefCounted

static var continue_requested := false
## 최초 새 게임 경로: 튜토리얼 완료 뒤 갈 씬 (비어 있으면 메인 메뉴). 튜토리얼이 읽고 비운다
static var after_tutorial_scene := ""
## 디버그 던전 (F1 메뉴): 새 판을 시작할 때 테스트용 값 (SP, 바닥 아이템) 을 넣는다. 한 번만 적용
static var debug_dungeon := false
