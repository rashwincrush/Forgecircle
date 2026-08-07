import { Skeleton } from "./skeleton";
import { Card, CardHeader, CardContent } from "./card";

const SkeletonStories = {
  title: "UI/Skeleton",
  component: Skeleton,
  tags: ["autodocs"],
};

export default SkeletonStories;

export const Default = {
  args: {
    className: "w-48 h-6",
  },
};

export const Circle = {
  args: {
    className: "w-12 h-12 rounded-full",
  },
};

export const CardLoading = {
  render: () => (
    <Card className="w-96">
      <CardHeader>
        <Skeleton className="w-32 h-4" />
        <Skeleton className="w-48 h-3" />
      </CardHeader>
      <CardContent className="space-y-2">
        <Skeleton className="w-full h-4" />
        <Skeleton className="w-full h-4" />
        <Skeleton className="w-2/3 h-4" />
      </CardContent>
    </Card>
  ),
};

export const TableRow = {
  render: () => (
    <div className="space-y-3 w-96">
      {[1, 2, 3].map((i) => (
        <div key={i} className="flex items-center gap-4">
          <Skeleton className="w-10 h-10 rounded-full" />
          <div className="flex-1 space-y-2">
            <Skeleton className="w-32 h-4" />
            <Skeleton className="w-48 h-3" />
          </div>
          <Skeleton className="w-20 h-8 rounded-lg" />
        </div>
      ))}
    </div>
  ),
};
