import SwiftUI

struct AboutView: View {
    @Environment(\.openURL) private var openURL
    @State private var isLicenseExpanded: Bool = false
    @State private var isTextualLicenseExpanded: Bool = false
    @State private var isSankeyLicenseExpanded: Bool = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 16) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 64, height: 64)
                        .cornerRadius(12)
                        .shadow(radius: 4)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Jobz")
                            .font(.system(size: 24, weight: .bold))
                        Text("Version 1.0.0 (Build 1)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("Modern macOS Job Application & Search Metrics Tracker")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.bottom, 8)
                
                Divider()
                
                // Open Source Licenses & Attributions Section
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "doc.text.fill")
                            .foregroundColor(.blue)
                        Text("Third-Party Open Source Software & Attributions")
                            .font(.title3)
                            .fontWeight(.semibold)
                    }
                    
                    Text("Jobz incorporates open-source software libraries. We acknowledge and express our gratitude to the authors and maintainers of these projects for their contributions.")
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                    // GRDB.swift Attribution Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text("GRDB.swift")
                                        .font(.headline)
                                    Text("v7.11.1")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.15))
                                        .foregroundColor(.blue)
                                        .cornerRadius(4)
                                    Text("MIT License")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.15))
                                        .foregroundColor(.green)
                                        .cornerRadius(4)
                                }
                                Text("A toolkit for SQLite database management in Swift.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Copyright © 2015-2025 Gwendal Roué")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                if let url = URL(string: "https://github.com/groue/GRDB.swift") {
                                    openURL(url)
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Text("GitHub")
                                    Image(systemName: "arrow.up.right.square")
                                }
                                .font(.caption)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                        }
                        
                        DisclosureGroup(
                            isExpanded: $isLicenseExpanded,
                            content: {
                                Text("""
Copyright (C) 2015-2025 Gwendal Roué

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
""")
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(8)
                                .padding(.top, 8)
                            },
                            label: {
                                Text(isLicenseExpanded ? "Hide Full License Text" : "View Full MIT License Text")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.accentColor)
                            }
                        )
                    }
                    .padding(16)
                    .background(Color(NSColor.secondarySystemFill))
                    .cornerRadius(12)
                    
                    // Textual Attribution Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text("Textual")
                                        .font(.headline)
                                    Text("v0.5.0")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.15))
                                        .foregroundColor(.blue)
                                        .cornerRadius(4)
                                    Text("MIT License")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.15))
                                        .foregroundColor(.green)
                                        .cornerRadius(4)
                                }
                                Text("A Markdown viewer for SwiftUI.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Copyright © 2025 Guillermo González")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                if let url = URL(string: "https://github.com/gonzalezreal/textual") {
                                    openURL(url)
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Text("GitHub")
                                    Image(systemName: "arrow.up.right.square")
                                }
                                .font(.caption)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                        }
                        
                        DisclosureGroup(
                            isExpanded: $isTextualLicenseExpanded,
                            content: {
                                Text("""
Copyright (C) 2025 Guillermo González

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
""")
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(8)
                                .padding(.top, 8)
                            },
                            label: {
                                Text(isTextualLicenseExpanded ? "Hide Full License Text" : "View Full MIT License Text")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.accentColor)
                            }
                        )
                    }
                    .padding(16)
                    .background(Color(NSColor.secondarySystemFill))
                    .cornerRadius(12)

                    // Sankey Attribution Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 8) {
                                    Text("Sankey")
                                        .font(.headline)
                                    Text("Bundled")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.15))
                                        .foregroundColor(.blue)
                                        .cornerRadius(4)
                                    Text("BSD 2-Clause")
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.15))
                                        .foregroundColor(.green)
                                        .cornerRadius(4)
                                }
                                Text("A native SwiftUI Sankey diagram library.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text("Copyright © 2022 Max Humber")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Button(action: {
                                if let url = URL(string: "https://github.com/maxhumber/Sankey") {
                                    openURL(url)
                                }
                            }) {
                                HStack(spacing: 4) {
                                    Text("GitHub")
                                    Image(systemName: "arrow.up.right.square")
                                }
                                .font(.caption)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.blue)
                        }

                        DisclosureGroup(
                            isExpanded: $isSankeyLicenseExpanded,
                            content: {
                                Text("""
BSD 2-Clause License

Copyright (c) 2022, Max Humber
All rights reserved.

Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
""")
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(NSColor.controlBackgroundColor))
                                .cornerRadius(8)
                                .padding(.top, 8)
                            },
                            label: {
                                Text(isSankeyLicenseExpanded ? "Hide Full License Text" : "View Full BSD License Text")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundColor(.accentColor)
                            }
                        )
                    }
                    .padding(16)
                    .background(Color(NSColor.secondarySystemFill))
                    .cornerRadius(12)
                }
                
                Spacer()
            }
            .padding(24)
        }
        .navigationTitle("About & Licenses")
    }
}

#Preview {
    AboutView()
}
