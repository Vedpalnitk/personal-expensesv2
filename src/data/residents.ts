export type ResidentSeed = {
  id: string;
  name: string;
  floor: string;
  role: string;
  contact: string;
  avatarUrl?: string;
};

export const defaultResidents: ResidentSeed[] = [
  {
    id: "resident-1",
    name: "Ananya Sharma",
    floor: "Household Pool",
    role: "Household Admin",
    contact: "ananya@aurora.home",
  },
  {
    id: "resident-2",
    name: "Rohan Iyer",
    floor: "Parents Suite",
    role: "Parents Suite Lead",
    contact: "rohan@aurora.home",
  },
  {
    id: "resident-3",
    name: "Meera Rao",
    floor: "Home Office",
    role: "Bills & Ops",
    contact: "meera@aurora.home",
  },
  {
    id: "resident-4",
    name: "Dev Malhotra",
    floor: "Guest Loft",
    role: "Project Lead",
    contact: "dev@aurora.home",
  },
];
