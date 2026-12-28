import { z } from "zod";

const idSchema = z.string().min(1).max(128).regex(/^[^/]+$/);
const dateSchema = z.string().refine(
  (value) =>
    /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})?$/.test(
      value,
    ) &&
    !Number.isNaN(Date.parse(value)),
);
const nullableString = z.string().nullable().optional();

export const intakeSubmissionSchema = z.strictObject({
  shareToken: z.string().regex(/^[A-Za-z0-9_-]{43}$/),
  submissionId: idSchema,
  name: z.string().trim().min(1).max(120),
  email: z.string().trim().email().max(254),
  phone: z
    .string()
    .trim()
    .min(3)
    .max(32)
    .regex(/^[+()\d.\s-]+$/)
    .refine((value) => /\d/.test(value)),
  service: z.string().trim().min(1).max(120),
  note: z.string().trim().max(2000).optional(),
});

export type IntakeLeadInput = Omit<
  z.infer<typeof intakeSubmissionSchema>,
  "shareToken" | "submissionId"
>;

export const intakeLeadSchema = z.strictObject({
  id: idSchema,
  type: z.literal("lead"),
  name: z.string(),
  company: z.null(),
  email: z.string(),
  phone: z.string(),
  service: z.string(),
  budget_cents: z.null(),
  stage: z.literal("newLead"),
  planned_status: z.null(),
  notes: z.string().nullable(),
  created_at: dateSchema,
  updated_at: dateSchema,
});

export type IntakeLead = z.infer<typeof intakeLeadSchema>;

export interface IntakeLeadResult {
  lead: IntakeLead;
  revision: number;
  created: boolean;
}

const lineItemSchema = z.strictObject({
  id: idSchema,
  name: z.string().min(1),
  quantity: z.number().int().positive(),
  unit_price_cents: z.number().int().nonnegative(),
});

const payloadSchemas = {
  contacts: z.strictObject({
    id: idSchema,
    type: z.enum(["lead", "client"]),
    name: z.string().min(1),
    company: nullableString,
    email: nullableString,
    phone: nullableString,
    service: nullableString,
    budget_cents: z.number().int().nonnegative().nullable().optional(),
    stage: z
      .enum(["newLead", "contacted", "qualified", "followUp"])
      .nullable()
      .optional(),
    planned_status: z
      .enum(["current", "inProgress", "delivered", "complicated", "completed", "cancelled"])
      .nullable()
      .optional(),
    notes: nullableString,
    created_at: dateSchema,
    updated_at: dateSchema,
  }),
  followUps: z.strictObject({
    id: idSchema,
    contact_id: idSchema,
    due_date: dateSchema,
    note: nullableString,
    completed_at: dateSchema.nullable().optional(),
  }),
  projects: z.strictObject({
    id: idSchema,
    contact_id: idSchema,
    quote_id: idSchema.nullable().optional(),
    title: z.string().min(1),
    agreed_price_cents: z.number().int().nonnegative(),
    status: z.enum(["inProgress", "delivered", "completed", "cancelled"]),
    deadline: dateSchema.nullable().optional(),
    created_at: dateSchema,
  }),
  quotes: z.strictObject({
    id: idSchema,
    contact_id: idSchema,
    title: z.string().min(1),
    issue_date: dateSchema,
    valid_until: dateSchema,
    discount_cents: z.number().int().nonnegative(),
    status: z.enum(["draft", "sent", "accepted", "rejected"]),
    items: z.array(lineItemSchema),
  }),
  payments: z.strictObject({
    id: idSchema,
    project_id: idSchema,
    amount_cents: z.number().int().positive(),
    date: dateSchema,
    method: z.enum(["bankTransfer", "cash", "card", "other"]),
    note: nullableString,
  }),
} as const;

export const entityTypes = [
  "contacts",
  "followUps",
  "projects",
  "quotes",
  "payments",
] as const;

export type EntityType = (typeof entityTypes)[number];

export const mutationSchema = z
  .strictObject({
    mutationId: idSchema,
    entityType: z.enum(entityTypes),
    entityId: idSchema,
    operation: z.enum(["upsert", "delete"]),
    payload: z.record(z.string(), z.unknown()),
    baseRevision: z.number().int().nonnegative(),
    clientUpdatedAt: dateSchema,
    sourceDeviceId: idSchema,
  })
  .superRefine((mutation, context) => {
    if (mutation.operation === "delete") {
      const result = z.strictObject({ id: idSchema }).safeParse(mutation.payload);
      if (!result.success || result.data.id !== mutation.entityId) {
        context.addIssue({
          code: "custom",
          path: ["payload"],
          message: "Delete payload id must match entityId",
        });
      }
      return;
    }

    const result = payloadSchemas[mutation.entityType].safeParse(mutation.payload);
    if (!result.success) {
      for (const issue of result.error.issues) {
        context.addIssue({
          code: "custom",
          path: issue.path,
          message: issue.message,
        });
      }
      return;
    }
    if (result.data.id !== mutation.entityId) {
      context.addIssue({
        code: "custom",
        path: ["payload", "id"],
        message: "Payload id must match entityId",
      });
    }
  });

export const pushBodySchema = z.strictObject({
  mutations: z.array(mutationSchema).min(1).max(100),
});

export type SyncMutation = z.infer<typeof mutationSchema>;

export interface StoredChange {
  entityType: EntityType;
  entityId: string;
  operation: "upsert" | "delete";
  payload: Record<string, unknown>;
  revision: number;
  updatedAt: string;
}

export interface PushResult {
  acceptedMutationIds: string[];
  newMutationIds: string[];
  serverRevision: number;
  updatedAt: string;
  entityRevisions: Record<string, number>;
}

export function entityRevisionKey(type: EntityType, id: string): string {
  return `${type}:${id}`;
}
