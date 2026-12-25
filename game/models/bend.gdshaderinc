// Fixed north view. Only distant -Z bends to keep lateral movement level.
// Tangent at the player. Keep collision and placement on the original plane.
global uniform vec4 horizon;
vec3 roll_ground(vec3 point, mat4 model){
 if(horizon.z<.001)return point;
 vec3 world_point=(model*vec4(point,1.)).xyz;
 float d=max(horizon.y-world_point.z-2.,0.);
 float arc=min(d,21.);
 float drop=arc*(2.*d-arc)*.026*horizon.z;
 // Only the inverse vertical column is needed, including nonuniform scales.
 vec3 up=vec3(model[0].y,model[1].y,model[2].y);
 vec3 lengths=vec3(dot(model[0].xyz,model[0].xyz),dot(model[1].xyz,model[1].xyz),dot(model[2].xyz,model[2].xyz));
 return point-drop*up/max(lengths,vec3(.00000001));
}
