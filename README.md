# Trekr

A free, private alternative to Strava for iPhone. Trekr reads your workouts and GPS routes from Apple Health (recorded by Apple Watch or any other app) and shows them without subscriptions, accounts or servers.

Безкоштовна приватна альтернатива Strava для iPhone: тренування й маршрути з Apple Health, без підписок і серверів.

## Features

- Workout list with activity filter (cycling, running, walking, other)
- Workout details: route map with start/finish, distance, time, pace or speed, max speed, elevation gain, calories
- Statistics by week / month / year with a bar chart
- Settings: how many workouts to load, hide workouts without distance
- Read-only access to Health — nothing is written or sent anywhere

## Requirements

- Xcode 26.3+ (runs on macOS Sequoia 15.6+)
- iOS 15.0+
- SwiftUI, HealthKit, MapKit — no third-party dependencies

## Project structure

```
Trekr/
  TrekrApp.swift            app entry point
  Health/WorkoutStore.swift HealthKit access (workouts, routes, caching)
  Model/                    formatting, activity types, route summary
  Views/                    tabs: workouts, workout detail + map, stats, settings
```
