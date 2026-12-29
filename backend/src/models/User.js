import mongoose from 'mongoose';

const onboardingSchema = new mongoose.Schema(
  {
    experienceLevel: {
      type: String,
      enum: ['beginner', 'intermediate', 'advanced'],
      default: 'beginner',
    },
    interests: {
      type: [String],
      default: ['flutter', 'mern'],
    },
    dailyTargetMinutes: {
      type: Number,
      enum: [10, 15, 30, 60],
      default: 15,
    },
    learningGoal: {
      type: String,
      trim: true,
      maxlength: 200,
      default: '',
    },
    completed: {
      type: Boolean,
      default: false,
    },
  },
  { _id: false }
);

const userSchema = new mongoose.Schema(
  {
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    passwordHash: {
      type: String,
      required: true,
    },
    name: {
      type: String,
      trim: true,
      maxlength: 80,
      default: 'Developer',
    },
    onboarding: {
      type: onboardingSchema,
      default: () => ({}),
    },
  },
  { timestamps: true }
);

export const User = mongoose.model('User', userSchema);
