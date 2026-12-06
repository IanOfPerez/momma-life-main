export interface RoleClaims {
  role: 'patient' | 'staff' | 'admin';
  isStaff: boolean;
}

export interface StaffInvitation {
  email: string;
  role: Exclude<RoleClaims['role'], 'patient'>;
  invitedBy: string;
  createdAt: number;
  status: 'pending' | 'accepted' | 'expired';
}