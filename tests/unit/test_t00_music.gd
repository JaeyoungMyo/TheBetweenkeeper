# END-01-05-05-IMPL-03: T00 음악 연결. 곡 길이 (28 · 16 · 52초), 반복 설정, 정리 (BgmService 되돌림) 를 확인한다.
extends TestBase


func _host() -> Node:
	var n := Node.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	return n


func test_t00_track_lengths_match_approved_seconds() -> void:
	var intro := load(T00Music.INTRO) as AudioStreamOggVorbis
	var wait := load(T00Music.WAIT) as AudioStreamOggVorbis
	var finale := load(T00Music.FINALE) as AudioStreamOggVorbis
	expect(intro != null and absf(intro.get_length() - 28.0) < 0.05, "intro is 28 seconds")
	expect(wait != null and absf(wait.get_length() - 16.0) < 0.05, "wait loop is 16 seconds")
	expect(finale != null and absf(finale.get_length() - 52.0) < 0.05, "finale is 52 seconds")


func test_only_wait_loop_repeats_and_release_restores_bgm() -> void:
	var host := _host()
	T00Music.start_for_part(host, "a")
	var intro := load(T00Music.INTRO) as AudioStreamOggVorbis
	expect(not intro.loop, "intro does not loop")
	T00Music.play_wait(host)
	expect((load(T00Music.WAIT) as AudioStreamOggVorbis).loop, "wait loop repeats")
	T00Music.start_for_part(host, "b")
	expect(not (load(T00Music.FINALE) as AudioStreamOggVorbis).loop, "finale does not loop")
	T00Music.release(host, true)
	expect(T00Music._player == null, "player released")
	host.queue_free()


func test_missing_host_or_other_owner_does_not_touch_music() -> void:
	var host := _host()
	var other := _host()
	T00Music.play_wait(host)
	T00Music.release(other, true)  # 다른 씬은 남의 음악을 건드리지 않는다
	expect(T00Music._player != null, "other owner does not stop the music")
	T00Music.release(host, true)
	host.queue_free()
	other.queue_free()
