# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Primarily a portfolio piece: recruiters and developers install the APK to judge the builder's craft. They use it the way a real user would, for a few minutes: chatting, asking it to do things, poking at settings.

## Product Purpose

A personal assistant for Android that turns plain requests, typed or spoken, into tasks, calendar events, expenses, notes and memories stored on the phone. Success is a first-time user saying something like "remind me to pay rent Friday" and watching it become a real, editable item within seconds.

## Positioning

It can run fully on the device: a downloaded Gemma model answers with nothing leaving the phone, and the vault, memory and backups are encrypted locally. Cloud replies use the user's own free Gemini key, never a server owned by the app.

## Operating Context

Short sessions on a phone, often one-handed, sometimes by voice. Requests come from daily life: deadlines, bills, appointments, receipts (photographed for OCR), PDFs.

## Capabilities and Constraints

- Chat (text and voice in, spoken replies out) with multiple sessions and automatic titles
- The agent proposes actions (task, calendar event, expense, memory, document) and the user confirms them
- Tasks with priority, deadline and recurrence; expenses; encrypted vault for documents; long-term memory
- Biometric app lock, encrypted ZIP backup, English and Urdu (RTL)
- Inference modes: on-device only, cloud only, hybrid
- Zero cost: no backend, no subscription, no paid services
- Flutter, Riverpod, ObjectBox/Drift; Android only (minSdk from Flutter defaults)

## Brand Commitments

Name: Mobile Assistant. No logo or brand assets beyond assets/icons/splash_icon.png.

## Evidence on Hand

No testimonials, user numbers or benchmarks. Do not invent any.

## Product Principles

- Show the work: every action the assistant takes is visible and reversible before it is saved.
- Private by default: say plainly what leaves the phone in each mode.
- Fast to first value: a new user reaches a useful result without configuring anything they don't need.

## Accessibility & Inclusion

Respect system font scale and Remove animations; Urdu needs right-to-left layout.
