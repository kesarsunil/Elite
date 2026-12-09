import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as patches

# Set fonts to Segoe UI Emoji and Segoe UI
plt.rcParams['font.sans-serif'] = ['Segoe UI Emoji', 'Segoe UI', 'DejaVu Sans']
plt.rcParams['font.family'] = 'sans-serif'

# Set MPLCONFIGDIR to temp
os.environ['MPLCONFIGDIR'] = os.path.join(os.environ.get('TEMP', '.'), 'matplotlib_cache')

def create_diagram():
    fig = plt.figure(figsize=(16, 25), dpi=300)
    ax = fig.add_subplot(111)
    ax.set_xlim(0, 16)
    ax.set_ylim(0, 25)
    ax.axis('off')
    
    # Background
    fig.patch.set_facecolor('#FFFFFF')
    ax.set_facecolor('#FFFFFF')

    # Helper function for drawing rounded boxes
    def draw_box(x, y, w, h, bg, border, lw=2.0, r=0.15):
        box = patches.FancyBboxPatch((x, y), w, h, boxstyle=f'round,pad=0.02,rounding_size={r}',
                                     facecolor=bg, edgecolor=border, linewidth=lw, zorder=2)
        ax.add_patch(box)
        return box

    def draw_arrow(x1, y1, x2, y2, color='#64748B', lw=2.0):
        ax.annotate('', xy=(x2, y2), xytext=(x1, y1),
                    arrowprops=dict(arrowstyle="-|>", color=color, lw=lw, mutation_scale=15),
                    zorder=1)

    # ==========================================
    # 1. TOP HEADER: FATT Application
    # ==========================================
    draw_box(4.0, 23.1, 8.0, 1.5, '#FFFFFF', '#1E3A8A', lw=2.5, r=0.2)
    # Phone Icon Badge
    draw_box(4.3, 23.35, 0.9, 1.0, '#EFF6FF', '#2563EB', lw=1.5, r=0.15)
    ax.text(4.75, 23.85, '📱', ha='center', va='center', fontsize=22)
    
    ax.text(8.3, 24.1, 'FATT', ha='center', va='center', fontsize=22, fontweight='bold', color='#1E3A8A')
    ax.text(8.3, 23.65, '(Faculty & Attendance Tracking Tool)', ha='center', va='center', fontsize=12, fontweight='bold', color='#2563EB')
    ax.text(8.3, 23.3, 'Mobile & Desktop Smart Campus Application', ha='center', va='center', fontsize=10, color='#475569')

    draw_arrow(8.0, 23.1, 8.0, 22.3, color='#1E3A8A', lw=2.2)

    # ==========================================
    # 2. USER AUTHENTICATION & ROLE MANAGEMENT
    # ==========================================
    draw_box(1.5, 21.0, 13.0, 1.3, '#F5F3FF', '#7C3AED', lw=2.0, r=0.2)
    # Shield Icon Badge
    draw_box(1.8, 21.15, 0.9, 1.0, '#EDE9FE', '#6D28D9', lw=1.5, r=0.15)
    ax.text(2.25, 21.65, '🛡️', ha='center', va='center', fontsize=20)
    
    ax.text(8.0, 21.8, 'User Authentication & Role Management', ha='center', va='center', fontsize=15, fontweight='bold', color='#4C1D95')
    ax.text(8.0, 21.35, '(Firebase Authentication & Multi-Tier Role-Based Access Control - RBAC)', ha='center', va='center', fontsize=11, color='#6D28D9')

    # Connecting arrows to 5 role cards
    role_xs = [2.0, 4.9, 7.8, 10.7, 13.6]
    for rx in role_xs:
        draw_arrow(rx, 21.0, rx, 20.1, color='#7C3AED', lw=1.8)

    # ==========================================
    # 3. FIVE STAKEHOLDER ROLE CARDS
    # ==========================================
    roles_data = [
        {
            'name': 'HOD', 'icon': '👨‍💼', 'x': 0.6, 'w': 2.75,
            'header_bg': '#10B981', 'card_bg': '#ECFDF5', 'border': '#059669',
            'bullets': [
                'Manage Students & Faculty',
                'Create Timetable & Schedules',
                'Assign Subjects & Time Slots',
                'Manage Login Credentials',
                'Post Placement Drives',
                'Review Credit Claims'
            ]
        },
        {
            'name': 'Faculty', 'icon': '👨‍🏫', 'x': 3.55, 'w': 2.75,
            'header_bg': '#2563EB', 'card_bg': '#EFF6FF', 'border': '#1D4ED8',
            'bullets': [
                'Mark Period Attendance',
                'Review Leave Applications',
                'Verify Supporting Documents',
                '24-Hour Attendance Edit',
                'Respond to Student Queries',
                'View Assigned Timetable'
            ]
        },
        {
            'name': 'Student', 'icon': '👩‍🎓', 'x': 6.5, 'w': 2.75,
            'header_bg': '#E11D48', 'card_bg': '#FFF1F2', 'border': '#BE123C',
            'bullets': [
                'View Attendance (% & Sub)',
                'Real-Time <75% Warnings',
                'Apply for Medical / OD Leave',
                'Raise Attendance Queries',
                'View Digital ID & Timetable',
                '3x Shake Accelerometer SOS'
            ]
        },
        {
            'name': 'Student Affairs', 'icon': '⚖️', 'x': 9.45, 'w': 2.75,
            'header_bg': '#D97706', 'card_bg': '#FFFBEB', 'border': '#B45309',
            'bullets': [
                'Anti-Ragging Complaints',
                'Hostel & Disciplinary Logs',
                'Photo Evidence Investigation',
                'Live Emergency SOS Feed',
                'Case Resolution Tracking',
                'Direct Phone Triage Call'
            ]
        },
        {
            'name': 'Campus Security', 'icon': '👮', 'x': 12.4, 'w': 2.75,
            'header_bg': '#0284C7', 'card_bg': '#F0F9FF', 'border': '#0369A1',
            'bullets': [
                'Inbound / Outbound Logs',
                'Verify Approved Outpasses',
                'Curfew & Late Entry Alerts',
                'Visitor & Vehicle Ledger',
                'Instant Panic Alarm Triage',
                'One-Touch Emergency Call'
            ]
        }
    ]

    card_y = 15.8
    card_h = 4.3

    for r in roles_data:
        # Card body
        draw_box(r['x'], card_y, r['w'], card_h, r['card_bg'], r['border'], lw=2.0, r=0.15)
        # Header Badge
        draw_box(r['x'] + 0.35, card_y + card_h - 0.7, r['w'] - 0.7, 0.55, r['header_bg'], r['border'], lw=1.5, r=0.15)
        ax.text(r['x'] + r['w']/2, card_y + card_h - 0.42, f"{r['icon']}  {r['name']}", ha='center', va='center',
                fontsize=11, fontweight='bold', color='#FFFFFF')
        
        # Bullets
        by = card_y + card_h - 1.05
        for b in r['bullets']:
            ax.text(r['x'] + 0.22, by, '•', fontsize=11, fontweight='bold', color=r['border'])
            ax.text(r['x'] + 0.42, by, b, fontsize=8.2, fontweight='medium', color='#1E293B', va='center')
            by -= 0.52

        # Connecting arrow from each role down to System Modules
        draw_arrow(r['x'] + r['w']/2, card_y, r['x'] + r['w']/2, 15.0, color=r['border'], lw=1.6)

    # ==========================================
    # 4. SYSTEM MODULES
    # ==========================================
    draw_box(0.6, 11.4, 14.8, 3.6, '#F8FAFC', '#94A3B8', lw=2.0, r=0.2)
    ax.text(8.0, 14.65, 'System Modules', ha='center', va='center', fontsize=14, fontweight='bold', color='#0F172A')

    modules = [
        # Row 1
        {'name': 'Attendance\nManagement', 'sub': '(Period-Wise / %)', 'icon': '📅', 'x': 1.0, 'y': 13.0, 'bg': '#EDE9FE', 'b': '#8B5CF6'},
        {'name': 'Leave Management\n(Medical / OD)', 'sub': '(PDF Verification)', 'icon': '📄', 'x': 4.55, 'y': 13.0, 'bg': '#CCFBF1', 'b': '#0D9488'},
        {'name': 'Attendance Queries\n& Correction', 'sub': '(24-Hour Edit Window)', 'icon': '💬', 'x': 8.1, 'y': 13.0, 'bg': '#FEF3C7', 'b': '#D97706'},
        {'name': 'Timetable & Faculty\nAssignment', 'sub': '(Dynamic Scheduling)', 'icon': '🕒', 'x': 11.65, 'y': 13.0, 'bg': '#FFE4E6', 'b': '#E11D48'},
        # Row 2
        {'name': 'Digital ID Card\n& Gate Pass', 'sub': '(Barcode Verification)', 'icon': '🪪', 'x': 1.0, 'y': 11.65, 'bg': '#DBEAFE', 'b': '#2563EB'},
        {'name': 'Multi-Channel\nNotifications', 'sub': '(FCM & Local Tray)', 'icon': '🔔', 'x': 4.55, 'y': 11.65, 'bg': '#E0E7FF', 'b': '#4F46E5'},
        {'name': 'Shake-to-SOS\nEmergency Alert', 'sub': '(3-Axis Accelerometer)', 'icon': '🚨', 'x': 8.1, 'y': 11.65, 'bg': '#FEE2E2', 'b': '#DC2626'},
        {'name': 'Campus Security &\nVisitor Ledger', 'sub': '(Perimeter Access)', 'icon': '🛡️', 'x': 11.65, 'y': 11.65, 'bg': '#CFFAFE', 'b': '#0891B2'},
    ]

    for m in modules:
        draw_box(m['x'], m['y'], 3.3, 1.15, m['bg'], m['b'], lw=1.5, r=0.15)
        # Icon
        ax.text(m['x'] + 0.45, m['y'] + 0.58, m['icon'], ha='center', va='center', fontsize=18)
        # Texts
        ax.text(m['x'] + 0.85, m['y'] + 0.72, m['name'], ha='left', va='center', fontsize=8.6, fontweight='bold', color='#0F172A')
        ax.text(m['x'] + 0.85, m['y'] + 0.28, m['sub'], ha='left', va='center', fontsize=7.2, color='#475569')

    draw_arrow(8.0, 11.4, 8.0, 10.6, color='#64748B', lw=2.2)

    # ==========================================
    # 5. BACKEND / APPLICATION ENGINE
    # ==========================================
    draw_box(0.6, 9.4, 14.8, 1.2, '#1E3A8A', '#3B82F6', lw=2.2, r=0.2)
    # Server Icon Badge
    draw_box(1.0, 9.55, 0.9, 0.9, '#1E40AF', '#60A5FA', lw=1.5, r=0.15)
    ax.text(1.45, 10.0, '🖥️', ha='center', va='center', fontsize=20)
    
    ax.text(8.0, 10.15, 'Backend / Application Engine', ha='center', va='center', fontsize=14, fontweight='bold', color='#FFFFFF')
    ax.text(8.0, 9.7, 'Flutter Cross-Platform Engine (Android & Windows)  •  Cloud REST Handlers  •  Background Services',
            ha='center', va='center', fontsize=10.2, color='#BFDBFE')

    draw_arrow(8.0, 9.4, 8.0, 8.6, color='#1E3A8A', lw=2.2)

    # ==========================================
    # 6. FIREBASE CLOUD SERVICES
    # ==========================================
    draw_box(0.6, 5.5, 14.8, 3.1, '#F5F3FF', '#A78BFA', lw=2.0, r=0.2)
    ax.text(8.0, 8.25, 'Firebase Cloud Services', ha='center', va='center', fontsize=13, fontweight='bold', color='#4C1D95')

    fb_services = [
        {'title': 'Authentication', 'sub': '(Firebase Auth)', 'detail': 'User Identity, Passwords &\nRBAC Security Rules', 'icon': '🔥', 'x': 1.0, 'bg': '#FFFFFF', 'b': '#DDD6FE'},
        {'title': 'Firestore Database', 'sub': '(NoSQL Cloud Storage)', 'detail': 'Schedules, Attendance, Queries,\nLeaves & Security Logs', 'icon': '📂', 'x': 4.55, 'bg': '#FFFFFF', 'b': '#DDD6FE'},
        {'title': 'Cloud Storage', 'sub': '(Documents & Files)', 'detail': 'Medical Certificates, OD Proofs\n& Grievance Photos', 'icon': '☁️', 'x': 8.1, 'bg': '#FFFFFF', 'b': '#DDD6FE'},
        {'title': 'Cloud Messaging', 'sub': '(FCM Push Engine)', 'detail': 'Background Absence Notices,\nSOS Alarms & Dispatches', 'icon': '📨', 'x': 11.65, 'bg': '#FFFFFF', 'b': '#DDD6FE'},
    ]

    for fb in fb_services:
        draw_box(fb['x'], 5.8, 3.3, 2.1, fb['bg'], fb['b'], lw=1.5, r=0.15)
        ax.text(fb['x'] + 1.65, 7.45, fb['icon'], ha='center', va='center', fontsize=18)
        ax.text(fb['x'] + 1.65, 6.95, fb['title'], ha='center', va='center', fontsize=9.2, fontweight='bold', color='#1E293B')
        ax.text(fb['x'] + 1.65, 6.65, fb['sub'], ha='center', va='center', fontsize=7.8, fontweight='semibold', color='#6D28D9')
        ax.text(fb['x'] + 1.65, 6.2, fb['detail'], ha='center', va='center', fontsize=7.4, color='#64748B')

    draw_arrow(8.0, 5.5, 8.0, 4.7, color='#7C3AED', lw=2.2)

    # ==========================================
    # 7. AUTOMATED & EDGE SERVICES
    # ==========================================
    draw_box(0.6, 3.4, 14.8, 1.3, '#ECFDF5', '#10B981', lw=2.0, r=0.2)
    # Gears icon badge
    draw_box(1.0, 3.55, 0.9, 1.0, '#D1FAE5', '#059669', lw=1.5, r=0.15)
    ax.text(1.45, 4.05, '⚙️', ha='center', va='center', fontsize=20)
    
    ax.text(8.0, 4.15, 'Automated & Edge Services', ha='center', va='center', fontsize=13, fontweight='bold', color='#065F46')
    ax.text(8.0, 3.75, 'Real-Time Attendance % Calculation   |   PDF Leave Processing   |   3-Axis Accelerometer SOS Triage   |   Push Queue',
            ha='center', va='center', fontsize=9.2, color='#047857')

    draw_arrow(8.0, 3.4, 8.0, 2.6, color='#10B981', lw=2.2)

    # ==========================================
    # 8. REAL-TIME CAMPUS UPDATES
    # ==========================================
    draw_box(0.6, 1.3, 14.8, 1.3, '#FAF5FF', '#A855F7', lw=2.0, r=0.2)
    # Users icon badge
    draw_box(1.0, 1.45, 0.9, 1.0, '#F3E8FF', '#9333EA', lw=1.5, r=0.15)
    ax.text(1.45, 1.95, '👥', ha='center', va='center', fontsize=20)
    
    ax.text(8.0, 2.05, 'Real-Time Student, Faculty & Security Updates', ha='center', va='center', fontsize=13, fontweight='bold', color='#581C87')
    ax.text(8.0, 1.65, '(Updated Attendance Metrics, Leave Status Sanctions, Timetable Sync, Security Panic Alarms, Heads-Up Tray Alerts)',
            ha='center', va='center', fontsize=9.2, color='#7E22CE')

    # Save outputs
    png_path = 'fatt_system_architecture.png'
    pdf_path = 'fatt_system_architecture.pdf'
    
    plt.savefig(png_path, dpi=300, bbox_inches='tight')
    plt.savefig(pdf_path, dpi=300, bbox_inches='tight')
    plt.close()
    print(f'Successfully generated {png_path} and {pdf_path}')

if __name__ == '__main__':
    create_diagram()
