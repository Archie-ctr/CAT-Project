# My Study Planner



**Student Name:** Archie K Gonwoe Jr  
**Registration Number:** 23686/2024  
**Course:** Advance Maobile Application 

**Institution:** UNIVERSITY OF LAY ADVENTISTS OF KIGALI (UNILAK)

---

A modern Flutter-based study planning application designed to help students organize study goals, prioritize subjects, track study hours, manage deadlines, and monitor academic progress.

The application uses **Flutter and Dart** for the frontend and communicates with a **PHP/MySQL backend API** for persistent data storage.

---

## 📚 Table of Contents

- [About the Project](#about-the-project)
- [Features](#features)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Project Structure](#project-structure)
- [Application Components](#application-components)
- [Dashboard](#dashboard)
- [Study Goals](#study-goals)
- [Priority Management](#priority-management)
- [Progress Tracking](#progress-tracking)
- [Search and Filtering](#search-and-filtering)
- [Deadlines](#deadlines)
- [Logging Study Hours](#logging-study-hours)
- [Backend API](#backend-api)
- [Database](#database)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Backend Setup](#backend-setup)
- [API Configuration](#api-configuration)
- [Running the Application](#running-the-application)
- [Building the Application](#building-the-application)
- [Validation](#validation)
- [Error Handling](#error-handling)
- [Future Improvements](#future-improvements)
- [Learning Objectives](#learning-objectives)
- [Author](#author)
- [License](#license)

---

## 📖 About the Project

**My Study Planner** is a student-focused academic productivity application developed with Flutter.

The application allows students to create and manage study goals based on subjects, planned study hours, priority levels, and deadlines.

Students can also record the actual number of hours they have studied and monitor their progress through individual progress bars and an overall dashboard.

The application communicates with a PHP API and MySQL database, allowing study information to be stored persistently rather than only within the application session.

---

## ✨ Features

### 🎯 Study Goal Management

Users can:

- Add new study goals
- Edit existing study goals
- Delete study goals
- Mark goals as completed
- Mark completed goals as unfinished
- Set planned study hours
- Add optional deadlines
- Assign priorities to goals

---

### 📊 Study Progress Tracking

The application provides study progress tracking for each goal.

Users can:

- Set planned study hours
- Record hours actually studied
- View individual goal progress
- View total planned hours
- View total studied hours
- View completed goals
- View overall completion percentage

---

### 🚩 Priority Management

Each study goal can have one of three priority levels:

- 🔴 High
- 🟠 Medium
- 🟢 Low

Goals are automatically organized according to completion status and priority.

The sorting order is:

1. Uncompleted High-priority goals
2. Uncompleted Medium-priority goals
3. Uncompleted Low-priority goals
4. Completed goals

---

### 🔎 Search and Filtering

Users can quickly find study goals using the search feature.

The application supports searching by subject name.

Users can also filter goals by priority:

- All
- High
- Medium
- Low

Search and priority filtering can be used together.

---

### 📅 Deadline Management

Users can optionally add deadlines to study goals.

Example:

```text
Subject: Mathematics
Study Hours: 10
Priority: High
Deadline: Dec 15
