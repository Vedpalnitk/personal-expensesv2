"use client";

import dynamic from "next/dynamic";
import { useMemo } from "react";
import type { EChartsOption } from "echarts";

const ReactECharts = dynamic(() => import("echarts-for-react"), { ssr: false });

type EChartsChartProps = {
  option: EChartsOption;
  height?: number;
  className?: string;
  onChartClick?: (params: unknown) => void;
};

export function EChartsChart({ option, height = 220, className, onChartClick }: EChartsChartProps) {
  const onEvents = useMemo(() => {
    if (!onChartClick) return undefined;
    return { click: onChartClick };
  }, [onChartClick]);

  return (
    <ReactECharts
      option={option}
      className={className}
      style={{ height, width: "100%" }}
      notMerge
      lazyUpdate
      onEvents={onEvents}
    />
  );
}
