package com.ecms.models;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "call_history")
public class CallHistory {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "contact_id")
    private Contact contact;

    @Column(name = "contact_name_snapshot", nullable = false, length = 120)
    private String contactNameSnapshot;

    @Column(name = "phone_number", nullable = false, length = 30)
    private String phoneNumber;

    @Column(name = "called_at", nullable = false)
    private Instant calledAt;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private CallPlatform platform;

    @Enumerated(EnumType.STRING)
    @Column(name = "calling_method", nullable = false, length = 40)
    private CallingMethod callingMethod;

    @Enumerated(EnumType.STRING)
    @Column(name = "call_status", nullable = false, length = 30)
    private CallStatus callStatus;

    @Column(columnDefinition = "TEXT")
    private String notes;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        if (this.calledAt == null) this.calledAt = now;
        if (this.createdAt == null) this.createdAt = now;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public Contact getContact() { return contact; }
    public void setContact(Contact contact) { this.contact = contact; }

    public String getContactNameSnapshot() { return contactNameSnapshot; }
    public void setContactNameSnapshot(String contactNameSnapshot) { this.contactNameSnapshot = contactNameSnapshot; }

    public String getPhoneNumber() { return phoneNumber; }
    public void setPhoneNumber(String phoneNumber) { this.phoneNumber = phoneNumber; }

    public Instant getCalledAt() { return calledAt; }
    public void setCalledAt(Instant calledAt) { this.calledAt = calledAt; }

    public CallPlatform getPlatform() { return platform; }
    public void setPlatform(CallPlatform platform) { this.platform = platform; }

    public CallingMethod getCallingMethod() { return callingMethod; }
    public void setCallingMethod(CallingMethod callingMethod) { this.callingMethod = callingMethod; }

    public CallStatus getCallStatus() { return callStatus; }
    public void setCallStatus(CallStatus callStatus) { this.callStatus = callStatus; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
