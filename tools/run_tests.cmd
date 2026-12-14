@echo off
call "%~dp0godot.cmd" --headless --import >nul
call "%~dp0godot.cmd" --headless -s res://tests/run_tests.gd
call "%~dp0godot.cmd" --headless -s res://tests/save_safety/run_save_safety.gd
