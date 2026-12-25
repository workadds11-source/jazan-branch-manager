import SwiftUI

struct TaskForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var task: DailyTask
    let isNew: Bool
    @State private var latText = ""
    @State private var lonText = ""

    var body: some View {
        Form {
            DatePicker("التاريخ", selection: $task.date, displayedComponents: .date)
            Section("اللوحة") {
                TextField("رقم اللوحة الإعلانية", text: $task.plateNumber)
                TextField("نوع اللوحة", text: $task.plateType)
                Picker("التيم", selection: $task.team) {
                    ForEach(Options.teams, id: \.self) { Text($0).tag($0) }
                }
                TextField("خط العرض", text: $latText).keyboardType(.decimalPad)
                TextField("خط الطول", text: $lonText).keyboardType(.decimalPad)
            }
            Section("العمل") {
                Picker("العمل السابق", selection: $task.previousWork) {
                    ForEach(Options.workTypes, id: \.self) { Text($0).tag($0) }
                }
                Picker("العمل الحالي", selection: $task.currentWork) {
                    ForEach(Options.workTypes, id: \.self) { Text($0).tag($0) }
                }
                TextField("الفرع", text: $task.branch)
                TextField("المشرف المباشر", text: $task.supervisor)
            }
            Section("المسؤولون (من العمال)") {
                if store.data.workers.isEmpty {
                    Text("أضف عمالاً أولاً من خانة العمال").foregroundStyle(.secondary)
                }
                ForEach(store.data.workers) { w in
                    Button {
                        if task.responsibleNames.contains(w.name) {
                            task.responsibleNames.removeAll { $0 == w.name }
                        } else { task.responsibleNames.append(w.name) }
                    } label: {
                        HStack {
                            Text(w.name).foregroundStyle(.primary)
                            Spacer()
                            if task.responsibleNames.contains(w.name) {
                                Image(systemName: "checkmark").foregroundStyle(Theme.purple)
                            }
                        }
                    }
                }
            }
        }
        .onAppear { latText = String(task.latitude); lonText = String(task.longitude) }
        .navigationTitle(isNew ? "مهمة جديدة" : "تعديل مهمة")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("حفظ") {
                    task.latitude = Double(latText) ?? task.latitude
                    task.longitude = Double(lonText) ?? task.longitude
                    if isNew { store.data.tasks.append(task) }
                    else if let i = store.data.tasks.firstIndex(where: { $0.id == task.id }) {
                        store.data.tasks[i] = task
                    }
                    dismiss()
                }
            }
        }
    }
}

struct DailyView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var selectedDate = Date()
    @State private var adding = false

    var dayTasks: [DailyTask] {
        store.data.tasks.filter {
            Calendar.current.isDate($0.date, inSameDayAs: selectedDate) &&
            (query.isEmpty || $0.plateNumber.contains(query) || $0.team.contains(query)
             || $0.responsibleNames.joined().contains(query))
        }
    }
    let headers = ["التاريخ", "رقم اللوحة الإعلانية", "نوع اللوحة", "التيم", "الإحداثيات",
                   "العمل السابق", "العمل الحالي", "الفرع", "المشرف", "المسؤولون"]
    var rows: [[String]] {
        dayTasks.map { [fmtDate($0.date), $0.plateNumber, $0.plateType, $0.team,
                        "\($0.latitude),\($0.longitude)", $0.previousWork, $0.currentWork,
                        $0.branch, $0.supervisor, $0.responsibleNames.joined(separator: "، ")] }
    }

    var body: some View {
        NavigationStack {
            VStack {
                DatePicker("اليوم", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(.horizontal)
                List {
                    if dayTasks.isEmpty { Text("لا مهام في هذا اليوم").foregroundStyle(.secondary) }
                    ForEach(dayTasks) { t in
                        NavigationLink {
                            TaskForm(task: t, isNew: false)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("لوحة إعلانية \(t.plateNumber) — \(t.team)").bold()
                                Text("\(t.previousWork) ← \(t.currentWork) • \(t.branch)")
                                    .font(.caption).foregroundStyle(.secondary)
                                if !t.responsibleNames.isEmpty {
                                    Text(t.responsibleNames.joined(separator: "، "))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .onDelete { idx in
                        let ids = idx.map { dayTasks[$0].id }
                        store.data.tasks.removeAll { ids.contains($0.id) }
                    }
                }
            }
            .navigationTitle("حركة أعمال الصيانة اليومية")
            .searchable(text: $query, prompt: "بحث")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    SectionToolbar(title: "حركة أعمال الصيانة اليومية", headers: headers, rows: rows) { parsed in
                        for r in parsed.dropFirst() where r.count >= 7 {
                            store.data.tasks.append(DailyTask(
                                date: selectedDate, plateNumber: r[1], plateType: r[2], team: r[3],
                                previousWork: r[5], currentWork: r[6],
                                branch: r.count > 7 ? r[7] : "جيزان",
                                supervisor: r.count > 8 ? r[8] : "مصعب محمد عثمان"))
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $adding) {
                NavigationStack { TaskForm(task: DailyTask(date: selectedDate), isNew: true) }
            }
        }
    }
}
