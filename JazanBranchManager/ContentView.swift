import SwiftUI

struct MoreView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            List {
                NavigationLink { CampaignsView() } label: {
                    Label("الحملات الإعلانية", systemImage: "megaphone.fill")
                }
                NavigationLink { CustodiesView() } label: {
                    Label("العهد المالية", systemImage: "banknote.fill")
                }
                NavigationLink { CarsView() } label: {
                    Label("السيارات", systemImage: "car.fill")
                }
                NavigationLink { WorkersView() } label: {
                    Label("العمال", systemImage: "person.2.fill")
                }
                NavigationLink { ReportsView() } label: {
                    Label("تقارير", systemImage: "doc.text.fill")
                }
            }
            .navigationTitle("المزيد")
            .navigationDestination(isPresented: Binding(
                get: { store.moreSection != nil },
                set: { if !$0 { store.moreSection = nil } })) {
                switch store.moreSection {
                case "campaigns": AnyView(CampaignsView())
                case "custodies": AnyView(CustodiesView())
                case "cars": AnyView(CarsView())
                case "workers": AnyView(WorkersView())
                case "reports": AnyView(ReportsView())
                default: AnyView(EmptyView())
                }
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        TabView(selection: $store.selectedTab) {
            HomeView()
                .tabItem { Label("الرئيسية", systemImage: "house.fill") }.tag(0)
            IncidentsView()
                .tabItem { Label("الحوادث", systemImage: "exclamationmark.triangle.fill") }.tag(1)
            SitesView()
                .tabItem { Label("مواقع اللوحات الإعلانية", systemImage: "mappin.and.ellipse") }.tag(2)
            DailyView()
                .tabItem { Label("الصيانة اليومية", systemImage: "calendar") }.tag(3)
            MoreView()
                .tabItem { Label("المزيد", systemImage: "ellipsis.circle.fill") }.tag(4)
        }
        .tint(Theme.purple)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
