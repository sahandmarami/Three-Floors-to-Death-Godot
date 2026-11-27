extends Node
## فاز صفر — ثابت‌های پروژه. هیچ منطق گیم‌پلی در این فاز وجود ندارد.
## Phase 0 — project constants only. Gameplay logic is intentionally absent.

## Canvas اصلی بازی در HTML مرجع: <canvas id="game" width="960" height="560">
const ORIGINAL_CANVAS := Vector2i(960, 560)

## نسخهٔ مرجع مهاجرت: HTML اصلی با اعمال همهٔ وصله‌ها تا v43
const REFERENCE_VERSION := "HTML v43 (تمام وصله‌ها اعمال شده)"

## پلتفرم هدف تعیین‌شده توسط کاربر
const TARGET_PLATFORM := "android"

## ریشه‌های دارایی‌ها (فقط مسیر؛ در فاز صفر هیچ دارایی‌ای در گیم‌پلی بارگذاری نمی‌شود)
const DIR_IMAGES := "res://assets/images"
const DIR_AUDIO := "res://assets/audio"
const DIR_FONTS := "res://assets/fonts"
const DIR_FONTS_TTF := "res://assets/fonts/ttf"
## اسپرایت‌های شخصیت‌ها — ایمپورت آزمایشی؛ استفاده در بازی نیازمند تأیید کاربر است.
const DIR_CHARACTERS := "res://assets/characters"
