# Codeway Flutter Developer Case Study - Image Processing & Analysis

**Smart Face Detection & Document Scanning** with Real-time Processing

Tags: Flutter | ML Kit | GetX | Computer Vision | PDF Export

---

## Contents

- [Welcome](#01-welcome)
- [Introduction](#02-introduction)
- [Technical Requirements](#03-technical-requirements)
- [Required Screens](#04-required-screens)
- [Design Reference - Screen Mockups](#05-design-reference---screen-mockups)
- [Bonus Features](#06-bonus-features)
- [Evaluation Criteria](#07-evaluation-criteria)
- [Submission Requirements](#08-submission-requirements)
- [Legal Notice](#legal-notice)

---

## 01 Welcome

Thank you for devoting your time to this case study. We greatly appreciate it.

In this case study, we aim to understand:

- Your approach to image processing and computer vision
- Your architectural decisions and code organization
- Your understanding of Flutter platform channels
- Potential areas for improvement

> **💡 Most Important**
>
> Most important of all, this case study will help us create a conversation space where we can exchange our thoughts and expectations on a deeper level.

---

## 02 Introduction

Build an intelligent image processing application that automatically detects content type (faces or documents) and applies appropriate processing pipelines. We prioritize reasoning, structure, and trade-offs over completeness or refinement.

### App Overview

- Home screen displaying history of processed images
- Smart image capture via camera or gallery
- Automatic content detection (Face vs Document)
- Face Flow: Detection → Crop → B&W Filter → Composite
- Document Flow: Edge Detection → Perspective Transform → PDF Export

---

## 03 Technical Requirements

### Core Requirements

#### 📊 State Management

Use `GetX` for reactive state management. Do not use setState.

#### 🖼️ Image Processing

Utilize `google_mlkit_face_detection` for face detection and `google_mlkit_text_recognition` for document/text detection.

#### 💾 Local Storage

Use `Hive` or `SQLite` for storing processing history metadata.

#### 📁 File Storage

Save processed images to device storage with proper organization.

#### 🏗️ Architecture

Follow clean architecture principles with proper separation of concerns.

### Face Processing Flow

1. Detect faces in the image using ML Kit Face Detection
2. For each detected face, extract the bounding rectangle
3. Crop the face region from the original image
4. Apply a black & white (grayscale) filter to the cropped face
5. Replace the original face region with the filtered version
6. Save the composite result to storage
7. Add entry to processing history with metadata

### Document/PDF Scanning Flow

1. Detect text regions using ML Kit Text Recognition
2. Identify document edges using edge detection algorithm
3. Apply perspective transformation to correct document angle
4. Crop to the detected document boundaries
5. Apply contrast enhancement for better readability
6. Convert the processed image to PDF format
7. Save PDF to device storage and update history

---

## 04 Required Screens

### 🏠 1. Home Screen

- Display a grid/list of previously processed images
- Each history item shows: thumbnail, processing type (Face/Doc), date
- Floating Action Button to start new image capture
- Option to view full result or delete history items

### 📷 2. Image Capture Screen

- Bottom sheet or dialog with two options: Camera / Gallery
- Camera preview with capture button
- Gallery picker integration

### ⚙️ 3. Processing Screen

- Shows the original image being processed
- Progress indicator with current step description
- Automatically routes to appropriate flow (Face/Document)

### ✨ 4. Result Screen

- Before/After comparison view (swipe or side-by-side)
- For Face Flow: Show original vs B&W face composite
- For Doc Flow: Show PDF result
- Done button (automatically saves to history)

### 📋 5. History Detail Screen

- Full-screen view of processed result
- Metadata display: date, processing type, file size
- For PDFs: Open in external PDF viewer option

---

## 05 Design Reference - Screen Mockups

### Home Screen

- ImageFlow
- Face Processed — Jan 14, 2026
- Document Scan — Jan 14, 2026
- Face Processed — Jan 14, 2026
- FAB: +

### Capture Modal

- Choose Source
- 📷 Camera
- 🖼️ Gallery

### Processing Screen

- Processing...
- Progress bar
- "Detecting faces..."

### Design Reference - Result Screens

**Face Processing Result**

- ← Face Result
- Before: Original
- After: B&W
- Done button

**Document Scan Result**

- ← PDF Created
- PDF icon
- Document Title
- Open PDF button

---

## 06 Bonus Features

Advanced UI details, edge cases, and bonus features are truly optional. Implement these features to demonstrate advanced skills. **Pick max 2 of them.**

### 🎯 Real-time Camera Overlay [Advanced]

Implement live preview with real-time detection overlays:

- For faces: Draw bounding boxes around detected faces
- For documents: Show edge detection guides and corner markers

### 📄 Multi-page PDF Support [Advanced]

Allow users to scan multiple pages into a single PDF:

- 'Add Page' button after each scan
- Reorder pages via drag-and-drop
- Preview all pages before final PDF export
- Option to remove individual pages

### ⚡ Batch Processing [Advanced]

Process multiple images at once:

- Select multiple images from gallery
- Queue-based processing with progress tracking
- Summary view of all processed results

### 📝 OCR Text Extraction [Advanced]

Extract and display text from scanned documents:

- Show extracted text alongside PDF
- Copy text to clipboard functionality
- Search within extracted text

---

## 07 Evaluation Criteria

We care more about reasoning, structure, and trade-offs than completeness or polish.

- ✨ **Code Quality** — Clean, readable code with proper naming conventions
- 🏛️ **Architecture** — Well-structured project following clean architecture principles
- 📊 **State Management** — Proper use of GetX with reactive patterns
- 🖼️ **Image Processing** — Correct implementation of detection and transformation algorithms
- 🎨 **UI/UX** — Intuitive interface with smooth transitions and feedback
- 🛡️ **Error Handling** — Graceful handling of edge cases and errors
- ⚡ **Performance** — Efficient processing without blocking the UI

---

## 08 Submission Requirements

You have one week to complete the case study. If you require additional time due to work commitments, please let us know, and we will be happy to accommodate your needs.

- Complete Flutter project source code (GitHub repository)
- README with setup instructions and dependencies
- Screen recording demonstrating app functionality

---

## Legal Notice

⚖️ **Legal Notice**

We acknowledge that any work and analysis to be produced during the implementation of this recruitment task shall be deemed as confidential information and we undertake not to disclose, share, and expose any information or work that obtained from the recruitment task to third parties, without your consent. This document and attachments are confidential, legally privileged and intended solely for the addressee. Access to this document by anyone else is unauthorized. If you are not the intended recipient, any disclosure, copying, distribution or any action taken or omitted to be taken in reliance on it, is prohibited and may be unlawful.

---

*Dream, measure, build, repeat* — Codeway
