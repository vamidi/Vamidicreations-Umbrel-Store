@echo off
rem Double-click this file and approve the UAC prompt.
rem It runs fix-docker.ps1 elevated in its own window.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','%~dp0fix-docker.ps1'"
