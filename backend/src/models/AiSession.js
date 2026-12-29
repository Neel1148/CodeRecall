import mongoose from 'mongoose';

const aiSessionSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    dateKey: {
      type: String,
      required: true,
    },
    requestCount: {
      type: Number,
      default: 0,
    },
    lastEndpoint: {
      type: String,
      default: '',
    },
  },
  { timestamps: true }
);

aiSessionSchema.index({ userId: 1, dateKey: 1 }, { unique: true });

export const AiSession = mongoose.model('AiSession', aiSessionSchema);
