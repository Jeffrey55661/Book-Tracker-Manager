# Book Tracker Manager

An iOS app for running a small library: keep track of books, members, and who has borrowed what. Built with SwiftUI and Core Data. All data is stored on the device.

## Features

**Books**
- Add, edit, and delete books with a title, author, optional ISBN, and category
- Search by title or author, and filter by category
- See at a glance whether a book is available or borrowed
- Create and delete categories

**Members**
- Add and delete members with a name and email
- View a member's active and past loans
- Borrow an available book for a member, with the due date set automatically

**Loans**
- See every loan with its borrowed, due, and returned dates
- Track status as Active, Overdue, or Returned
- Return a book, which makes it available again

## Requirements

- iOS 26.1 or later (iPhone or iPad)
- A version of Xcode that includes the iOS 26.1 SDK or later

There are no third-party dependencies.

## Getting started

```bash
git clone https://github.com/Jeffrey55661/Book-Tracker-Manager.git
cd Book-Tracker-Manager
open BookTrackerManager.xcodeproj
```

Choose a simulator and press **Cmd+R**. To run on a physical device, select your own team under **Signing & Capabilities** first.

## Project structure

```
BookTrackerManager/
├── BookTrackerManagerApp.swift       App entry point
├── ContentView.swift                 Tab bar (Books, Members, Loans)
├── Persistence.swift                 Core Data stack
├── BookTrackerManager.xcdatamodeld   Core Data model
├── Model/LibraryHolder.swift         App state, fetching, and data changes
├── Helpers/Helper.swift              Loan status logic
└── Views/                            One file per tab
```

## Data model

| Entity | Attributes | Relationships |
| --- | --- | --- |
| Book | title, author, isbn, isAvailable, addedAt | one category, many loans |
| Category | name | many books |
| Member | name, email, joinedAt | many loans |
| Loan | borrowedAt, dueAt, returnedAt | one book, one member |

Deleting a book or member also deletes their loans. Deleting a category keeps its books.
