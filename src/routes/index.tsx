import { createFileRoute } from "@tanstack/react-router";
import { useEffect } from "react";

export const Route = createFileRoute("/")({
  component: Index,
});

function Index() {
  useEffect(() => {
    window.location.replace("/home.html");
  }, []);
  return (
    <div style={{display:"flex",minHeight:"100vh",alignItems:"center",justifyContent:"center",fontFamily:"system-ui"}}>
      <p>Loading Smart Parking India…</p>
    </div>
  );
}
