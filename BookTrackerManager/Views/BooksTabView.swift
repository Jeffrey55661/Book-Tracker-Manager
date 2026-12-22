//
//  BooksTabView.swift
//  BookTrackerManager
//
//  Created by Jeffrey Chiang on 2026-02-10.
//

import SwiftUI
import CoreData

struct BooksTabView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @State private var showAddBook = false
    @State private var showManageCategory = false
    @State private var selectedCategoryID: NSManagedObjectID? = nil
    @State private var searchDraft: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search books...", text: $searchDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(12)
                .background(.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal)
                .onChange(of: searchDraft) { _, newValue in
                    holder.setSearch(newValue, context)
                }

                categoryBar
                
                if holder.books.isEmpty {
                    Spacer()
                    
                    Text("No books found.")
                    
                    Spacer()
                } else {
                    List {
                        ForEach(holder.books) { book in
                            
                            NavigationLink {
                                EditBookView(book: book).environmentObject(holder)
                            } label: {
                                HStack(spacing: 12) {
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(book.title ?? "")
                                            .font(.headline)

                                        Text("By: \(book.author ?? "")")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)

                                        if let cat = book.category?.name {
                                            Text("Category: \(cat)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    Text(book.isAvailable ? "Available ✅" : "Borrowed ❌")
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                }
                            }
                        }
                        .onDelete(perform: deleteBooks)
                    }
                }
            }
            .navigationTitle("Book Tracker")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Manage Category") {
                        showManageCategory = true
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Book") {
                        showAddBook = true
                    }
                }
            }
            .sheet(isPresented: $showAddBook) {
                AddBookView()
                    .environmentObject(holder)
            }
            .sheet(isPresented: $showManageCategory) {
                CategoriesView()
                    .environmentObject(holder)
            }
            .onAppear {
                holder.refreshAll(context)
            }
            .onChange(of: selectedCategoryID) { _, _ in
                holder.refreshBooks(context)
            }
        }
    }

    private func deleteBooks(at offsets: IndexSet) {
        offsets
            .map { holder.books[$0] }
            .forEach { book in
                holder.deleteBook(book, context)
            }
    }
    
    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                
                Button {
                    holder.setCategory(nil, context)
                } label: {
                    Text("All")
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            holder.selectedCategory == nil
                            ? Color.primary.opacity(0.12)
                            : Color.clear
                        )
                        .clipShape(Capsule())
                }
                
                ForEach(holder.categories) { c in
                    Button {
                        holder.setCategory(c, context)
                    } label: {
                        Text(c.name ?? "Category")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                holder.selectedCategory == c
                                ? Color.primary.opacity(0.12)
                                : Color.clear
                            )
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

struct AddBookView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var author = ""
    @State private var isbn = ""

    @State private var selectedCategoryID: NSManagedObjectID? = nil

    private var selectedCategory: Category? {
        guard let id = selectedCategoryID else { return nil }
        return holder.categories.first { $0.objectID == id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Book:") {
                    TextField("Title", text: $title)
                    TextField("Author", text: $author)
                    TextField("ISBN (optional)", text: $isbn)
                }
                
                Section("Category:") {
                    Picker("Category", selection: $selectedCategoryID) {
                        Text("None").tag(NSManagedObjectID?.none)
                        ForEach(holder.categories) { c in
                            Text(c.name!).tag(Optional(c.objectID))
                        }
                    }
                }
                
                Section {
                    Button("Save") {
                        holder.createBook(
                            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                            author: author.trimmingCharacters(in: .whitespacesAndNewlines),
                            isbn: isbn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil: isbn.trimmingCharacters(in: .whitespacesAndNewlines),
                            category: selectedCategory,
                            context
                        )
                        dismiss()
                    }
                    .disabled(title.isEmpty || author.isEmpty)
                    
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle("Add New Book")
        }
    }
}

struct EditBookView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @Environment(\.dismiss) private var dismiss
    
    @ObservedObject var book: Book
    
    @State private var title: String = ""
    @State private var author: String = ""
    @State private var isbn: String = ""
    
    @State private var selectedCategoryID: NSManagedObjectID? = nil
    
    var body: some View {
        Form {
            Section("Book") {
                TextField("Title", text: $title)
                TextField("Author", text: $author)
                TextField("ISBN", text: $isbn)
            }
            
            Section("Category:") {
                Picker("Category", selection: $selectedCategoryID) {
                    Text("None").tag(NSManagedObjectID?.none)
                    ForEach(holder.categories) { c in
                        Text(c.name!).tag(Optional(c.objectID))
                    }
                }
            }
            
            Section {
                Button("Save") {
                    book.title = title
                    book.author = author
                    book.isbn = isbn.isEmpty ? nil : isbn
                    
                    if let id = selectedCategoryID {
                        book.category = holder.categories.first { $0.objectID == id }
                    } else {
                        book.category = nil
                    }
                    
                    try? context.save()
                    holder.refreshBooks(context)
                    dismiss()
                }
                
                Button("Cancel") {
                    dismiss()
                }
                .foregroundStyle(.red)
            }
        }
        .navigationTitle("Edit Book")
        .onAppear {
            title = book.title ?? ""
            author = book.author ?? ""
            isbn = book.isbn ?? ""
            selectedCategoryID = book.category?.objectID
        }
    }
}

struct CategoriesView: View {
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""

    var body: some View {
        List {
            Section("Create a New Category") {
                TextField("Category name", text: $name)
                Button("Add") {
                    holder.createCategory(name: name, context)
                    name = ""
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            Section("Existing Categories") {
                ForEach(holder.categories) { c in
                    Text(c.name ?? "Category")
                }
                .onDelete(perform: delete)
            }
            
            Section() {
                Button("Cancel") {
                    dismiss()
                }
                .foregroundStyle(.red)
            }
        }
        .navigationTitle("Categories")
        .onAppear { holder.refreshCategories(context) }
    }

    private func delete(at offsets: IndexSet) {
        offsets.map { holder.categories[$0] }.forEach { holder.deleteCategory($0, context) }
    }
}

#Preview {
    BooksTabView()
}
