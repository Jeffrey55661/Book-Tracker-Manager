//
//  MembersTabView.swift
//  BookTrackerManager
//
//  Created by Jeffrey Chiang on 2026-02-10.
//

import SwiftUI

struct MembersTabView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @State private var showAdd = false

    @State private var name = ""
    @State private var email = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                if holder.members.isEmpty {
                    Text("No members found.")
                } else {
                    List{
                        ForEach(holder.members) { member in
                            NavigationLink {
                                MemberDetailView(member: member)
                            } label: {
                                HStack(spacing: 12) {
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Name: \(member.name ?? "")")
                                            .font(.headline)
                                        Text("Email: \(member.email ?? "")")
                                            .font(.subheadline)
                                    }
                                }
                            }
                        }
                        .onDelete { offsets in
                            offsets.map { holder.members[$0] }.forEach { member in
                                holder.deleteMember(member, context)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Members")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Text("Add Member")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                NavigationStack {
                    Form {
                        Section("Member Info") {
                            TextField("Name", text: $name)
                            TextField("Email", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                            
                            if !email.isEmpty && !isValidEmail {
                                Text("Please enter a valid email address.")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                        
                        Section{
                            Button("Save") {
                                let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                                let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                                
                                guard !cleanName.isEmpty, !cleanEmail.isEmpty else { return }
                                holder.createMember(name: cleanName, email: cleanEmail, context)
                                
                                name = ""
                                email = ""
                                showAdd = false
                            }
                            .disabled(
                                name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                                email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            
                            Button("Cancel") {
                                name = ""
                                email = ""
                                showAdd = false
                            }
                            .foregroundStyle(.red)
                        }
                    }
                    .navigationTitle("Add Member")
                }
            }
            .onAppear {
                holder.refreshMembers(context)
            }
        }
    }
    
    private var isValidEmail: Bool {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)

        let pattern = #"^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$"#
        return NSPredicate(format: "SELF MATCHES[c] %@", pattern)
            .evaluate(with: trimmed)
    }
}

struct MemberDetailView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    let member: Member

    @State private var showBorrow = false

    private var activeLoans: [Loan] {
        holder.loans.filter { $0.member == member && $0.returnedAt == nil }
    }

    private var pastLoans: [Loan] {
        holder.loans.filter { $0.member == member && $0.returnedAt != nil }
    }

    var body: some View {
        List {
            Section("Member's Name and Email") {
                Text(member.name!)
                Text(member.email!)
            }

            Section("Active Loans") {
                if activeLoans.isEmpty {
                    Text("No active loans.")
                } else {
                    ForEach(activeLoans) { loan in
                        ActiveLoan(loan: loan)
                    }
                }
            }
            
            Section("Past Loans") {
                if pastLoans.isEmpty {
                    Text("No past loans.")
                } else {
                    ForEach(pastLoans) { loan in
                        PastLoan(loan: loan)
                    }
                }
            }
            
            Section{
                Button("Borrow a Book") {
                    showBorrow = true
                }
            }
        }
        .navigationTitle("Member's Details")
        .sheet(isPresented: $showBorrow) {
            BorrowBookView(member: member)
                .environmentObject(holder)
        }
        .onAppear {
            holder.refreshLoans(context)
            holder.refreshBooks(context)
        }
    }
}

private struct ActiveLoan: View {
    let loan: Loan

    var body: some View {
        HStack{
            VStack(alignment: .leading, spacing: 4) {
                Text(loan.book?.title ?? "")
                    .font(.headline)

                Text("By: \(loan.book?.author ?? "")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text("Due at: \(loan.dueAt!.formatted(date: .abbreviated, time: .omitted))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct PastLoan: View {
    let loan: Loan

    var body: some View {
        HStack{
            VStack(alignment: .leading, spacing: 4) {
                Text(loan.book?.title ?? "")
                    .font(.headline)

                Text("By: \(loan.book?.author ?? "")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text("Returned at: \(loan.returnedAt!.formatted(date: .abbreviated, time: .omitted))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

struct BorrowBookView: View {
    
    @Environment(\.managedObjectContext) private var context
    @EnvironmentObject private var holder: LibraryHolder
    @Environment(\.dismiss) private var dismiss

    let member: Member
    @State private var selectedBook: Book? = nil
    @State private var dueDays: Int = 6

    private var availableBooks: [Book] {
        holder.books.filter { $0.isAvailable }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Select a Book") {
                    if availableBooks.isEmpty {
                        Text("No books are available.")
                    } else {
                        Picker("Book:", selection: $selectedBook) {
                            Text("None").tag(Book?.none)
                            ForEach(availableBooks) { book in
                                Text("\(book.title ?? "") - By: \(book.author ?? "")").tag(Book?.some(book))
                            }
                        }
                    }
                    
                    Text("Borrowed books are due for 7 days.")
                        .foregroundStyle(.red)
                }
                
                Section{
                    Button("Borrow Book") {
                        guard let book = selectedBook else { return }
                        holder.borrowBook(member: member, book: book, dueDays: dueDays, context)
                        dismiss()
                    }
                    .disabled(selectedBook == nil)
                    
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle("Borrow a Book")
            .onAppear {
                holder.refreshBooks(context)
            }
        }
    }
}
