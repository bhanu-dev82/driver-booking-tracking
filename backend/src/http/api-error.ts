export interface FieldError {
  field: string;
  message: string;
}

/** An expected failure that is safe to show to the client. */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message: string,
    readonly fields?: FieldError[],
  ) {
    super(message);
  }
}
