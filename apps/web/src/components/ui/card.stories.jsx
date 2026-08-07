import { Card, CardHeader, CardTitle, CardDescription, CardContent, CardFooter } from "./card";
import { Button } from "./button";

const CardStories = {
  title: "UI/Card",
  component: Card,
  tags: ["autodocs"],
};

export default CardStories;

export const Default = {
  render: () => (
    <Card className="w-96">
      <CardHeader>
        <CardTitle>Institution Overview</CardTitle>
        <CardDescription>Summary of your institution's alumni network</CardDescription>
      </CardHeader>
      <CardContent>
        <p className="text-sm text-slate-600">1,250 alumni • 45 events • 120 job postings</p>
      </CardContent>
      <CardFooter>
        <Button variant="default" size="sm">View Details</Button>
      </CardFooter>
    </Card>
  ),
};

export const StatsCard = {
  render: () => (
    <Card className="w-64">
      <CardHeader>
        <CardDescription>Total Alumni</CardDescription>
        <CardTitle>1,250</CardTitle>
      </CardHeader>
      <CardContent>
        <p className="text-xs text-emerald-600 font-medium">+12% this month</p>
      </CardContent>
    </Card>
  ),
};

export const EmptyCard = {
  render: () => (
    <Card className="w-96">
      <CardContent className="pt-6 text-center">
        <p className="text-sm text-slate-400">No data available yet</p>
      </CardContent>
    </Card>
  ),
};
