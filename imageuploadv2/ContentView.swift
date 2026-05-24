//
//  ContentView.swift
//  imageuploadv2
//
//  Created by Sheila Raymundo Ramos on 5/23/26.
//

import SwiftUI
import PhotosUI

#if os(macOS)
import AppKit
typealias PlatformImage = NSImage
#else
import UIKit
typealias PlatformImage = UIImage
#endif

struct ContentView: View {
    @State private var posts: [Post] = []
    @State private var selectedImage: PlatformImage?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var caption = ""
    @State private var username = "sheila.creates"
    @State private var registeredUser = RegisteredUser(username: "sheila.creates", email: "sheila@example.com", password: "password")
    @State private var isAuthenticated = false
    @State private var showUploadPanel = false
    @State private var selectedSection: SidebarSection = .home
    @State private var notifications: [AppNotification] = []

    var body: some View {
        Group {
            if isAuthenticated {
                mainApp
            } else {
                AuthView(
                    registeredUser: $registeredUser,
                    onLogin: handleLogin,
                    onRegister: handleRegister
                )
            }
        }
        .macWindowMinimumSize()
        .sheet(isPresented: $showUploadPanel) {
            UploadSheet(
                selectedImage: $selectedImage,
                selectedPhotoItem: $selectedPhotoItem,
                caption: $caption,
                username: $username,
                onChooseImage: chooseImage,
                onPost: addPost
            )
            .frame(maxWidth: 520, maxHeight: 620)
        }
        .task(id: selectedPhotoItem) {
            await loadSelectedPhotoItem()
        }
    }

    private var mainApp: some View {
        GeometryReader { proxy in
            if proxy.size.width < 760 {
                compactFeed
            } else {
                NavigationView {
                    sidebar
                    selectedContent(horizontalPadding: 34, includesHeader: true)
                }
            }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 10) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.pink)
                Text("PhotoGram")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
            }
            .padding(.top, 26)

            VStack(alignment: .leading, spacing: 8) {
                SidebarButton(section: .home, selectedSection: $selectedSection)
                SidebarButton(section: .explore, selectedSection: $selectedSection)
                SidebarButton(section: .notifications, selectedSection: $selectedSection)
                SidebarButton(section: .profile, selectedSection: $selectedSection)
            }

            Spacer()

            Button(action: prepareUpload) {
                Label("Create Post", systemImage: "plus.app.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .background(
                LinearGradient(
                    colors: [Color.pink, Color.orange],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: Color.pink.opacity(0.25), radius: 10, x: 0, y: 5)

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Signed in as")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack(spacing: 8) {
                        AvatarView(name: username, size: 30)
                        Text("@\(username)")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                    }
                }

                Button(action: logout) {
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
            .padding(.bottom, 18)
        }
        .padding(.horizontal, 22)
        .frame(minWidth: 230, idealWidth: 250, maxWidth: 280)
        .background(AppColors.windowBackground)
    }

    private var feed: some View {
        feedLayout(horizontalPadding: 34, includesHeader: true)
    }

    private var compactFeed: some View {
        VStack(spacing: 0) {
            compactHeader
            selectedContent(horizontalPadding: 14, includesHeader: false)
            compactTabBar
        }
        .background(AppColors.pageBackground.ignoresSafeArea())
    }

    @ViewBuilder
    private func selectedContent(horizontalPadding: CGFloat, includesHeader: Bool) -> some View {
        switch selectedSection {
        case .home:
            feedLayout(horizontalPadding: horizontalPadding, includesHeader: includesHeader)
        case .explore:
            ExploreView(posts: posts, onUpload: prepareUpload)
        case .notifications:
            NotificationsView(notifications: notifications, onUpload: prepareUpload)
        case .profile:
            ProfileView(username: username, posts: posts, onUpload: prepareUpload)
        }
    }

    private func feedLayout(horizontalPadding: CGFloat, includesHeader: Bool) -> some View {
        ZStack {
            AppColors.pageBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    if includesHeader {
                        header
                    }
                    storyRow

                    if posts.isEmpty {
                        EmptyFeedView(onUpload: prepareUpload)
                    } else {
                        ForEach($posts) { $post in
                            PostCard(
                                post: $post,
                                onLiked: { addNotification(icon: "heart.fill", title: "You liked a post", message: post.caption) },
                                onUnliked: { addNotification(icon: "heart.slash", title: "Like removed", message: post.caption) },
                                onBookmarked: { addNotification(icon: "bookmark.fill", title: "Post saved", message: post.caption) },
                                onCommented: { comment in
                                    addNotification(icon: "bubble.right.fill", title: "New comment", message: comment)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.vertical, 20)
                .frame(maxWidth: 740)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var compactHeader: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.pink)
                Text("PhotoGram")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }

            Spacer()

            Button(action: prepareUpload) {
                Image(systemName: "plus.app.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.pink)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)

            Button(action: logout) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 36, height: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(AppColors.windowBackground)
    }

    private var compactTabBar: some View {
        HStack(spacing: 0) {
            ForEach(SidebarSection.allCases, id: \.self) { section in
                Button {
                    selectedSection = section
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: section.icon)
                            .font(.system(size: 20, weight: .semibold))
                        Text(section.title)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundColor(selectedSection == section ? .pink : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                }
                .buttonStyle(.plain)
            }
        }
        .background(AppColors.windowBackground)
        .overlay(
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1),
            alignment: .top
        )
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(selectedSection.title)
                    .font(.system(size: 30, weight: .bold))
                Text("Upload photos, write captions, and build a local social feed.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            Button(action: prepareUpload) {
                Label("Upload", systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .background(AppColors.controlBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.black.opacity(0.08), lineWidth: 1)
            )
        }
    }

    private var storyRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                StoryBubble(name: "Your Story", symbol: "plus")
                    .onTapGesture(perform: prepareUpload)

                ForEach(posts.prefix(6)) { post in
                    StoryBubble(name: post.username, symbol: post.symbolName)
                }
            }
            .padding(16)
        }
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }

    private func prepareUpload() {
        selectedImage = nil
        selectedPhotoItem = nil
        caption = ""
        showUploadPanel = true
    }

    private func chooseImage() {
        #if os(macOS)
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        if panel.runModal() == .OK,
           let url = panel.url,
           let image = PlatformImage(contentsOf: url) {
            selectedImage = image
        }
        #endif
    }

    private func loadSelectedPhotoItem() async {
        guard let selectedPhotoItem = selectedPhotoItem else { return }

        do {
            if let data = try await selectedPhotoItem.loadTransferable(type: Data.self),
               let image = PlatformImage(data: data) {
                selectedImage = image
            }
        } catch {
            selectedImage = nil
        }
    }

    private func addPost() {
        guard let selectedImage = selectedImage else { return }

        let trimmedCaption = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let post = Post(
            username: trimmedUsername.isEmpty ? "new.creator" : trimmedUsername,
            caption: trimmedCaption.isEmpty ? "Shared a new photo." : trimmedCaption,
            image: selectedImage,
            gradient: [.pink, .orange],
            symbolName: "person.crop.circle.fill",
            likes: 0,
            comments: []
        )

        posts.insert(post, at: 0)
        addNotification(icon: "photo.fill", title: "Photo uploaded", message: post.caption)
        selectedSection = .home
        caption = ""
        self.selectedImage = nil
        selectedPhotoItem = nil
        showUploadPanel = false
    }

    private func addNotification(icon: String, title: String, message: String) {
        let notification = AppNotification(icon: icon, title: title, message: message)
        notifications.insert(notification, at: 0)
    }

    private func handleLogin(username: String) {
        self.username = username
        selectedSection = .home
        isAuthenticated = true
        addNotification(icon: "person.fill.checkmark", title: "Logged in", message: "Welcome back, @\(username).")
    }

    private func handleRegister(user: RegisteredUser) {
        registeredUser = user
        username = user.username
        selectedSection = .home
        isAuthenticated = true
        addNotification(icon: "person.badge.plus", title: "Account created", message: "Welcome to PhotoGram, @\(user.username).")
    }

    private func logout() {
        isAuthenticated = false
        showUploadPanel = false
        selectedImage = nil
        selectedPhotoItem = nil
        caption = ""
    }
}

private struct UploadSheet: View {
    @Binding var selectedImage: PlatformImage?
    @Binding var selectedPhotoItem: PhotosPickerItem?
    @Binding var caption: String
    @Binding var username: String

    let onChooseImage: () -> Void
    let onPost: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Create New Post")
                        .font(.title2.weight(.bold))
                    Text("Choose an image and add a caption.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }

            imagePicker

            VStack(alignment: .leading, spacing: 8) {
                Text("Username")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                TextField("username", text: $username)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Caption")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
                TextEditor(text: $caption)
                    .font(.body)
                    .frame(height: 92)
                    .padding(6)
                    .background(AppColors.textBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.black.opacity(0.1), lineWidth: 1)
                    )
            }

            Spacer()

            HStack {
                Spacer()
                Button(action: onPost) {
                    Label("Share Post", systemImage: "paperplane.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)
                .background(selectedImage == nil ? Color.gray : Color.pink)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .disabled(selectedImage == nil)
            }
        }
        .padding(24)
        .background(AppColors.windowBackground)
    }

    private var imagePicker: some View {
        #if os(macOS)
        Button(action: onChooseImage) {
            imagePickerContent
        }
        .buttonStyle(.plain)
        #else
        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
            imagePickerContent
        }
        .buttonStyle(.plain)
        #endif
    }

    private var imagePickerContent: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(AppColors.controlBackground)

            if let selectedImage = selectedImage {
                GeometryReader { proxy in
                    PlatformImageView(image: selectedImage)
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 46))
                    Text("Choose Image")
                        .font(.headline)
                    Text("PNG, JPG, HEIC, and other supported image formats")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: selectedImage == nil ? [7] : []))
                .foregroundColor(Color.black.opacity(0.16))
        )
    }
}

private struct AuthView: View {
    @Binding var registeredUser: RegisteredUser
    let onLogin: (String) -> Void
    let onRegister: (RegisteredUser) -> Void

    @State private var mode: AuthMode = .login
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var message = ""

    var body: some View {
        ZStack {
            AppColors.pageBackground
                .ignoresSafeArea()

            VStack(spacing: 22) {
                brandHeader
                authCard
            }
            .padding(24)
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var brandHeader: some View {
        VStack(spacing: 10) {
            Image(systemName: "camera.aperture")
                .font(.system(size: 46, weight: .semibold))
                .foregroundColor(.pink)
            Text("PhotoGram")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text(mode == .login ? "Sign in to continue." : "Create your PhotoGram account.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private var authCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                AuthModeButton(title: "Login", isSelected: mode == .login) {
                    mode = .login
                    message = ""
                }
                AuthModeButton(title: "Register", isSelected: mode == .register) {
                    mode = .register
                    message = ""
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                if mode == .register {
                    TextField("Username", text: $username)
                        .textFieldStyle(.roundedBorder)
                }

                TextField("Email or username", text: $email)
                    .textFieldStyle(.roundedBorder)

                SecureField("Password", text: $password)
                    .textFieldStyle(.roundedBorder)

                if mode == .register {
                    SecureField("Confirm password", text: $confirmPassword)
                        .textFieldStyle(.roundedBorder)
                }
            }

            if !message.isEmpty {
                Text(message)
                    .font(.caption)
                    .foregroundColor(.pink)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: submit) {
                Label(mode == .login ? "Login" : "Create Account", systemImage: mode == .login ? "person.fill.checkmark" : "person.badge.plus")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .background(Color.pink)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(20)
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }

    private func submit() {
        let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanConfirmPassword = confirmPassword.trimmingCharacters(in: .whitespacesAndNewlines)

        switch mode {
        case .login:
            guard !cleanEmail.isEmpty, !cleanPassword.isEmpty else {
                message = "Enter your email or username and password."
                return
            }

            let matchesIdentity = cleanEmail == registeredUser.email || cleanEmail == registeredUser.username
            guard matchesIdentity, cleanPassword == registeredUser.password else {
                message = "Account not found. Register first or check your password."
                return
            }

            message = ""
            onLogin(registeredUser.username)
        case .register:
            guard !cleanUsername.isEmpty, !cleanEmail.isEmpty, !cleanPassword.isEmpty else {
                message = "Complete all fields to register."
                return
            }

            guard cleanPassword == cleanConfirmPassword else {
                message = "Passwords do not match."
                return
            }

            guard cleanPassword.count >= 6 else {
                message = "Password must be at least 6 characters."
                return
            }

            message = ""
            onRegister(RegisteredUser(username: cleanUsername, email: cleanEmail, password: cleanPassword))
        }
    }
}

private struct AuthModeButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundColor(isSelected ? .white : .primary)
                .background(isSelected ? Color.pink : AppColors.pageBackground)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct ExploreView: View {
    let posts: [Post]
    let onUpload: () -> Void

    private var columns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 6),
            GridItem(.flexible(), spacing: 6)
        ]
    }

    var body: some View {
        ZStack {
            AppColors.pageBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Explore")
                        .font(.system(size: 30, weight: .bold))

                    if posts.isEmpty {
                        EmptyFeedView(onUpload: onUpload)
                    } else {
                        LazyVGrid(columns: columns, spacing: 6) {
                            ForEach(posts) { post in
                                ProfileGridTile(post: post)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct NotificationsView: View {
    let notifications: [AppNotification]
    let onUpload: () -> Void

    var body: some View {
        ZStack {
            AppColors.pageBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Notifications")
                        .font(.system(size: 30, weight: .bold))

                    if notifications.isEmpty {
                        EmptyNotificationsView(onUpload: onUpload)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(notifications) { notification in
                                NotificationRow(notification: notification)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct NotificationRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.pink.opacity(0.12))
                Image(systemName: notification.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.pink)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(notification.title)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(notification.timeText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(notification.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
        }
        .padding(14)
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct EmptyNotificationsView: View {
    let onUpload: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "bell.badge")
                .font(.system(size: 48, weight: .semibold))
                .foregroundColor(.pink)
            Text("No Notifications Yet")
                .font(.title3.weight(.bold))
            Text("Upload, like, save, or comment on a photo to see activity here.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onUpload) {
                Label("Upload Photo", systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .background(Color.pink)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
        .padding(.horizontal, 20)
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct ProfileView: View {
    let username: String
    let posts: [Post]
    let onUpload: () -> Void

    private var totalLikes: Int {
        posts.reduce(0) { $0 + $1.likes }
    }

    private var columns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 4),
            GridItem(.flexible(), spacing: 4),
            GridItem(.flexible(), spacing: 4)
        ]
    }

    var body: some View {
        ZStack {
            AppColors.pageBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    profileHeader
                    Divider()
                    gallery
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var profileHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 18) {
                AvatarView(name: username, size: 78)
                    .layoutPriority(1)

                HStack(spacing: 0) {
                    ProfileStat(value: posts.count, title: "Posts")
                    ProfileStat(value: totalLikes, title: "Likes")
                    ProfileStat(value: posts.reduce(0) { $0 + $1.comments.count }, title: "Comments")
                }
                .frame(maxWidth: .infinity)
            }

            Text("@\(username)")
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onUpload) {
                Label("Upload Photo", systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .background(Color.pink)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }

    private var gallery: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gallery")
                .font(.headline)

            if posts.isEmpty {
                EmptyFeedView(onUpload: onUpload)
            } else {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(posts) { post in
                        ProfileGridTile(post: post)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }
}

private struct ProfileStat: View {
    let value: Int
    let title: String

    var body: some View {
        VStack(alignment: .center, spacing: 2) {
            Text("\(value)")
                .font(.headline.weight(.bold))
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ProfileGridTile: View {
    let post: Post

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(colors: post.gradient, startPoint: .topLeading, endPoint: .bottomTrailing)

                if let image = post.image {
                    PlatformImageView(image: image)
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                } else {
                    Image(systemName: post.symbolName)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipped()
    }
}

private struct EmptyFeedView: View {
    let onUpload: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "photo.badge.plus")
                .font(.system(size: 48, weight: .semibold))
                .foregroundColor(.pink)
            Text("No Posts Yet")
                .font(.title3.weight(.bold))
            Text("Upload your first photo to start the feed.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onUpload) {
                Label("Upload Photo", systemImage: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
            .foregroundColor(.white)
            .background(Color.pink)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
        .padding(.horizontal, 20)
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct PostCard: View {
    @Binding var post: Post
    let onLiked: () -> Void
    let onUnliked: () -> Void
    let onBookmarked: () -> Void
    let onCommented: (String) -> Void
    @State private var commentText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                AvatarView(name: post.username, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.username)
                        .font(.headline)
                    Text(post.timestampText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button(action: {}) {
                    Image(systemName: "ellipsis")
                        .font(.title3)
                }
                .buttonStyle(.plain)
            }
            .padding(16)

            GeometryReader { proxy in
                ZStack {
                    LinearGradient(colors: post.gradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                    if let image = post.image {
                        PlatformImageView(image: image)
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .clipped()
                    } else {
                        Image(systemName: post.symbolName)
                            .font(.system(size: 92, weight: .light))
                            .foregroundColor(.white.opacity(0.88))
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .clipped()

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 18) {
                    IconToggleButton(isOn: $post.isLiked, offIcon: "heart", onIcon: "heart.fill", activeColor: .pink) {
                        post.likes = max(0, post.likes + (post.isLiked ? 1 : -1))
                        if post.isLiked {
                            onLiked()
                        } else {
                            onUnliked()
                        }
                    }
                    Button(action: {}) {
                        Image(systemName: "bubble.right")
                    }
                    .buttonStyle(.plain)
                    Button(action: {}) {
                        Image(systemName: "paperplane")
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    IconToggleButton(isOn: $post.isBookmarked, offIcon: "bookmark", onIcon: "bookmark.fill", activeColor: .primary) {
                        if post.isBookmarked {
                            onBookmarked()
                        }
                    }
                }
                .font(.system(size: 22))

                Text("\(post.likes) likes")
                    .font(.subheadline.weight(.bold))

                VStack(alignment: .leading, spacing: 3) {
                    Text(post.username)
                        .font(.subheadline.weight(.bold))
                    Text(post.caption)
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                }

                if !post.comments.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(post.comments) { comment in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(comment.author)
                                    .font(.caption.weight(.bold))
                                Text(comment.text)
                                    .font(.caption)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add a comment...", text: $commentText)
                        .textFieldStyle(.roundedBorder)
                    Button("Post", action: addComment)
                        .disabled(commentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(16)
        }
        .background(AppColors.controlBackground)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
    }

    private func addComment() {
        let trimmedText = commentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        post.comments.append(Comment(author: "you", text: trimmedText))
        onCommented(trimmedText)
        commentText = ""
    }
}

private struct PlatformImageView: View {
    let image: PlatformImage

    var body: some View {
        #if os(macOS)
        Image(nsImage: image)
            .resizable()
        #else
        Image(uiImage: image)
            .resizable()
        #endif
    }
}

private struct IconToggleButton: View {
    @Binding var isOn: Bool
    let offIcon: String
    let onIcon: String
    let activeColor: Color
    var onToggle: (() -> Void)? = nil

    var body: some View {
        Button {
            isOn.toggle()
            onToggle?()
        } label: {
            Image(systemName: isOn ? onIcon : offIcon)
                .foregroundColor(isOn ? activeColor : .primary)
        }
        .buttonStyle(.plain)
    }
}

private struct SidebarButton: View {
    let section: SidebarSection
    @Binding var selectedSection: SidebarSection

    var body: some View {
        Button {
            selectedSection = section
        } label: {
            Label(section.title, systemImage: section.icon)
                .font(.system(size: 16, weight: selectedSection == section ? .semibold : .regular))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(selectedSection == section ? Color.pink.opacity(0.12) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct StoryBubble: View {
    let name: String
    let symbol: String

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(
                        LinearGradient(colors: [.orange, .pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 3
                    )
                    .frame(width: 66, height: 66)
                Circle()
                    .fill(AppColors.windowBackground)
                    .frame(width: 58, height: 58)
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.pink)
            }
            Text(name)
                .font(.caption)
                .lineLimit(1)
                .frame(width: 78)
        }
    }
}

private struct AvatarView: View {
    let name: String
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.pink, .orange],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text(initials)
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }

    private var initials: String {
        let pieces = name
            .split(separator: ".")
            .compactMap { $0.first }
        return String(pieces.prefix(2)).uppercased()
    }
}

private enum SidebarSection: CaseIterable {
    case home
    case explore
    case notifications
    case profile

    var title: String {
        switch self {
        case .home:
            return "Home"
        case .explore:
            return "Explore"
        case .notifications:
            return "Notifications"
        case .profile:
            return "Profile"
        }
    }

    var icon: String {
        switch self {
        case .home:
            return "house.fill"
        case .explore:
            return "safari"
        case .notifications:
            return "heart"
        case .profile:
            return "person.crop.circle"
        }
    }
}

private struct Post: Identifiable {
    let id = UUID()
    var username: String
    var caption: String
    var image: PlatformImage?
    var gradient: [Color]
    var symbolName: String
    var likes: Int
    var comments: [Comment]
    var isLiked = false
    var isBookmarked = false
    let createdAt = Date()

    var timestampText: String {
        let minutes = max(1, Int(Date().timeIntervalSince(createdAt) / 60))
        return minutes == 1 ? "1 minute ago" : "\(minutes) minutes ago"
    }

}

private enum AuthMode {
    case login
    case register
}

private struct RegisteredUser {
    var username: String
    var email: String
    var password: String
}

private struct Comment: Identifiable {
    let id = UUID()
    var author: String
    var text: String
}

private struct AppNotification: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let message: String
    let createdAt = Date()

    var timeText: String {
        let seconds = Int(Date().timeIntervalSince(createdAt))
        if seconds < 60 {
            return "now"
        }

        let minutes = seconds / 60
        return minutes == 1 ? "1m" : "\(minutes)m"
    }
}

private extension View {
    @ViewBuilder
    func macWindowMinimumSize() -> some View {
        #if os(macOS)
        self.frame(minWidth: 980, minHeight: 680)
        #else
        self
        #endif
    }
}

private enum AppColors {
    static var windowBackground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    static var pageBackground: Color {
        #if os(macOS)
        Color(nsColor: .underPageBackgroundColor)
        #else
        Color(uiColor: .secondarySystemBackground)
        #endif
    }

    static var controlBackground: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    static var textBackground: Color {
        #if os(macOS)
        Color(nsColor: .textBackgroundColor)
        #else
        Color(uiColor: .tertiarySystemBackground)
        #endif
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
