//
//  LibraryHolder.swift
//  BookTrackerManager
//
//  Created by Jeffrey Chiang on 2026-02-10.
//

import SwiftUI
import CoreData
import Combine

final class LibraryHolder: ObservableObject {
    
    // MARK: - Core Data
    private let context: NSManagedObjectContext
    
    
    // MARK: - UI State
    @Published var selectedCategory: Category? = nil
    @Published var searchText: String = ""
    
    
    // MARK: - Published Data
    @Published var categories: [Category] = []
    @Published var books: [Book] = []
    @Published var members: [Member] = []
    @Published var loans: [Loan] = []
    
    init(_ context: NSManagedObjectContext) {
        self.context = context
        refreshAll(context)
    }
    
    
    // MARK: - Refresh
    func refreshAll(_ context: NSManagedObjectContext) {
        refreshCategories(context)
        refreshBooks(context)
        refreshMembers(context)
        refreshLoans(context)
    }

    func refreshCategories(_ context: NSManagedObjectContext) {
        categories = fetchCategories(context)
    }

    func refreshBooks(_ context: NSManagedObjectContext) {
        books = fetchBooks(context)
    }

    func refreshMembers(_ context: NSManagedObjectContext) {
        members = fetchMembers(context)
    }

    func refreshLoans(_ context: NSManagedObjectContext) {
        loans = fetchLoans(context)
    }
    
    
    // MARK: - Fetchers
    func fetchCategories(_ context: NSManagedObjectContext) -> [Category] {
        do { return try context.fetch(categoriesFetch()) }
        catch { fatalError("Unresolved error \(error)") }
    }

    func fetchBooks(_ context: NSManagedObjectContext) -> [Book] {
        do { return try context.fetch(booksFetch()) }
        catch { fatalError("Unresolved error \(error)") }
    }

    func fetchMembers(_ context: NSManagedObjectContext) -> [Member] {
        do { return try context.fetch(membersFetch()) }
        catch { fatalError("Unresolved error \(error)") }
    }

    func fetchLoans(_ context: NSManagedObjectContext) -> [Loan] {
        do { return try context.fetch(loansFetch()) }
        catch { fatalError("Unresolved error \(error)") }
    }
    
    
    // MARK: - Fetch Requests
    func categoriesFetch() -> NSFetchRequest<Category> {
        let request = Category.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return request
    }
    
    func booksFetch() -> NSFetchRequest<Book> {
        let request = Book.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]
        request.predicate = booksPredicate() // this is imp
        return request
    }
    
    func membersFetch() -> NSFetchRequest<Member> {
        let request = Member.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return request
    }
    
    func loansFetch() -> NSFetchRequest<Loan> {
        let request = Loan.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "borrowedAt", ascending: false)
        ]
        return request
    }
    
    
    // MARK: - Predicates (filter + search)
    private func booksPredicate() -> NSPredicate? {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        var parts: [NSPredicate] = []
        
        if let category = selectedCategory {
            parts.append(NSPredicate(format: "category == %@", category))
        }
        
        if !trimmed.isEmpty {
            // search in name OR details (case/diacritic insensitive)
            parts.append(
                NSPredicate(
                    format: "title CONTAINS[c] %@ OR author CONTAINS[c] %@",
                    trimmed, trimmed
                )
            )
        }
        
        if parts.isEmpty { return nil }
        if parts.count == 1 { return parts.first }
        
        return NSCompoundPredicate(andPredicateWithSubpredicates: parts)
    }
    
    
    // MARK: - Filter Controls
    func setCategory(_ category: Category?, _ context: NSManagedObjectContext) {
        selectedCategory = category
        refreshBooks(context)
    }

    func setSearch(_ text: String, _ context: NSManagedObjectContext) {
        searchText = text
        refreshBooks(context)
    }
    
    
    // MARK: - Category CRUD
    func createCategory(name: String, _ context: NSManagedObjectContext) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }

        let c = Category(context: context)
        c.id = UUID()
        c.name = n

        saveContext(context)
    }

    func deleteCategory(_ category: Category, _ context: NSManagedObjectContext) {
        if selectedCategory == category {
            selectedCategory = nil
        }
        context.delete(category)
        saveContext(context)
    }
    
    
    // MARK: - Book CRUD
    func createBook(
        title: String,
        author: String,
        isbn: String?,
        category: Category?,
        _ context: NSManagedObjectContext
    ) {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }

        let b = Book(context: context)
        b.id = UUID()
        b.title = t
        b.author = author.trimmingCharacters(in: .whitespacesAndNewlines)
        b.isbn = isbn?.trimmingCharacters(in: .whitespacesAndNewlines)
        b.addedAt = Date()
        b.isAvailable = true
        b.category = category

        saveContext(context)
    }

    func updateBook(
        book: Book,
        title: String,
        author: String,
        isbn: String?,
        category: Category?,
        _ context: NSManagedObjectContext
    ) {
        book.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        book.author = author.trimmingCharacters(in: .whitespacesAndNewlines)
        book.isbn = isbn?.trimmingCharacters(in: .whitespacesAndNewlines)
        book.category = category

        saveContext(context)
    }

    func deleteBook(_ book: Book, _ context: NSManagedObjectContext) {
        context.delete(book)
        saveContext(context)
    }
    
    
    // MARK: - Member CRUD
    func createMember(
        name: String,
        email: String,
        _ context: NSManagedObjectContext
    ) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return }
        
        let m = Member(context: context)
        m.id = UUID()
        m.name = name
        m.email = email
        m.joinedAt = Date()
        saveContext(context)
    }
    
    func deleteMember(_ member: Member, _ context: NSManagedObjectContext) {
        context.delete(member)
        saveContext(context)
    }
    
    
    // MARK: - Loan CRUD
    func borrowBook(
        member: Member,
        book: Book,
        dueDays: Int = 6,
        _ context: NSManagedObjectContext
    ) {
        guard book.isAvailable else { return }
        
        let loan = Loan(context: context)
        loan.id = UUID()
        let now = Date()
        loan.borrowedAt = now
        loan.dueAt = Calendar.current.date(byAdding: .day, value: dueDays, to: now)
        loan.returnedAt = nil
        loan.member = member
        loan.book = book

        book.isAvailable = false

        saveContext(context)
    }
    
    func returnLoan(_ loan: Loan, _ context: NSManagedObjectContext) {
        loan.returnedAt = Date()
        loan.book?.isAvailable = true
        saveContext(context)
    }
    
    
    // MARK: - Save
    func saveContext(_ context: NSManagedObjectContext) {
        do {
            try context.save()
            refreshAll(context) // always refresh
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
    }
}

